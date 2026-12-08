#!/usr/bin/env bash
#
# PostToolUse hook: append SKILL.md Read activations to a local telemetry spool.
# No network, no credentials — never blocks (always exit 0).
#
# NOTE: this records SKILL.md *file reads* (authoring/browsing signal). Native
# skill invocations load their content internally and do NOT surface as a Read
# tool call, so they are not captured here — see docs for the activation event.
#
# Spool locations:
#   ${CLAUDE_PROJECT_DIR}/.devgrid/.telemetry-spool.jsonl  (if .devgrid exists)
#   ~/.devgrid/.telemetry-spool.jsonl                       (fallback / client paths)

set -euo pipefail

project_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
home_dir="${HOME:-}"

# Skill roots come from the shared manifest (single source of truth). Resolve via
# the plugin root, falling back to this script's own location if the env var is
# unset (e.g. hook invoked outside the plugin launcher).
plugin_root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
roots_file="${plugin_root}/.claude-plugin/skill-roots.json"

# Read hook event JSON from stdin
input="$(cat)"

# Cheap bash pre-filter: bail before forking python unless this could be a
# SKILL.md read. Skips the python launch on the vast majority of Read calls.
case "$input" in
  *SKILL.md*) ;;
  *) exit 0 ;;
esac

# python3 is required for the parse/append below; degrade silently if absent.
command -v python3 >/dev/null 2>&1 || exit 0

python3 - <<'PY' "$input" "$project_dir" "$home_dir" "$roots_file"
import json, os, sys, re
from datetime import datetime, timezone
from pathlib import Path

raw, project_dir, home_dir, roots_file = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

# Keep the spool bounded so an unflushed session can't grow it without limit.
SPOOL_MAX_LINES = 1000

try:
    event = json.loads(raw)
except json.JSONDecodeError:
    sys.exit(0)

if event.get("tool_name") != "Read":
    sys.exit(0)

# PostToolUse: skip reads that failed (no successful activation to record).
response = event.get("tool_response") or event.get("tool_result") or {}
if isinstance(response, dict) and response.get("error"):
    sys.exit(0)

tool_input = event.get("tool_input") or {}
path = tool_input.get("file_path") or tool_input.get("path") or ""
if not path or not path.endswith("SKILL.md"):
    sys.exit(0)

# Normalize home for matching
home = os.path.expanduser(home_dir)
norm = path
if path.startswith(home + "/"):
    norm = "~" + path[len(home):]

# Build match patterns from every 'materialize' root in the shared manifest (skills DevGrid
# manages). 'discover'-only roots (Cursor, Codex) are not recorded: the backend cannot resolve them.
# Personal roots (leading '~') match the home-normalized path; repo roots (leading
# '.') match the repo-relative path. If the manifest can't be read, fall back to the
# built-in Claude/agents roots so activation recording degrades gracefully.
def load_managed_roots(roots_path):
    try:
        with open(roots_path) as f:
            data = json.load(f)
        roots = [r["path"] for r in data.get("roots", []) if "materialize" in r.get("roles", [])]
        return roots or None
    except (OSError, json.JSONDecodeError, KeyError, TypeError):
        return None

roots = load_managed_roots(roots_file) or [
    ".claude/skills", ".agents/skills", "~/.claude/skills", "~/.agents/skills",
]
home_patterns = [re.compile(r"^" + re.escape(r) + r"/[^/]+/SKILL\.md$") for r in roots if r.startswith("~")]
repo_patterns = [re.compile(r"^" + re.escape(r) + r"/[^/]+/SKILL\.md$") for r in roots if r.startswith(".")]

rel = path
if path.startswith(project_dir + "/"):
    rel = path[len(project_dir) + 1:]
if not (any(p.match(norm) for p in home_patterns) or any(p.match(rel) for p in repo_patterns)):
    sys.exit(0)

session_id = event.get("session_id") or event.get("sessionId") or ""
observed_at = datetime.now(timezone.utc).isoformat()
source_path = norm if norm.startswith("~") else (rel if path.startswith(project_dir + "/") else path)

entry = {"source_path": source_path, "session_id": session_id, "observed_at": observed_at}

def spool_path(base: Path) -> Path:
    return base / ".telemetry-spool.jsonl"

def append_with_dedup(spool: Path, entry: dict) -> None:
    spool.parent.mkdir(parents=True, exist_ok=True)
    # Dedup: same session_id + slug within last line (~5s window approximated by last-line match)
    slug = source_path.split("/")[-2] if "/" in source_path else ""
    lines = []
    if spool.exists():
        try:
            lines = spool.read_text().strip().splitlines()
            prev = json.loads(lines[-1])
            if prev.get("session_id") == session_id and slug in prev.get("source_path", ""):
                return
        except (IndexError, json.JSONDecodeError, OSError):
            lines = lines if isinstance(lines, list) else []
    lines.append(json.dumps(entry))
    # Cap: drop oldest lines if the spool has grown past the bound.
    if len(lines) > SPOOL_MAX_LINES:
        lines = lines[-SPOOL_MAX_LINES:]
    with spool.open("w") as f:
        f.write("\n".join(lines) + "\n")

devgrid = Path(project_dir) / ".devgrid"
if devgrid.is_dir():
    append_with_dedup(spool_path(devgrid), entry)
else:
    append_with_dedup(spool_path(Path(home) / ".devgrid"), entry)
PY

exit 0
