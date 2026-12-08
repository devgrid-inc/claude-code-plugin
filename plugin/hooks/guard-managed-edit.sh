#!/usr/bin/env bash
#
# PreToolUse(Write|Edit) hook: advisory-only guard for DevGrid-managed skill files.
#
# If a Write/Edit targets a repo file that is tracked in .devgrid/lock.yaml, emit a
# non-blocking note that local edits get overwritten on the next sync and that the
# right path is /devgrid:skills:push. This NEVER blocks the edit and NEVER does any
# network/credential work — it only adds context. Always exits 0.
#
# Scope: repo-managed files only (anchored on .devgrid/lock.yaml). Personal
# ~/.claude/skills/ edits are intentionally not warned (no lockfile to anchor on).

set -euo pipefail

project_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
lock="${project_dir}/.devgrid/lock.yaml"

# Repo materialize roots come from the shared manifest (single source of truth).
plugin_root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
roots_file="${plugin_root}/.claude-plugin/skill-roots.json"

# Cheap bash pre-filter: nothing to do without a repo lock, and skip payloads that
# can't reference a managed skills path before forking python.
[ -f "$lock" ] || exit 0

input="$(cat)"
case "$input" in
  *skills/*) ;;
  *) exit 0 ;;
esac

command -v python3 >/dev/null 2>&1 || exit 0

python3 - <<'PY' "$input" "$project_dir" "$lock" "$roots_file"
import json, sys

raw, project_dir, lock_path, roots_file = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

try:
    event = json.loads(raw)
except json.JSONDecodeError:
    sys.exit(0)

if event.get("tool_name") not in ("Write", "Edit"):
    sys.exit(0)

tool_input = event.get("tool_input") or {}
path = tool_input.get("file_path") or tool_input.get("path") or ""
if not path:
    sys.exit(0)

# Reduce to a repo-relative path.
rel = path
if path.startswith(project_dir + "/"):
    rel = path[len(project_dir) + 1:]

# Only consider repo-scope 'materialize' roots — the dirs DevGrid actually writes
# and manages. Third-party discover-only roots (cursor, codex) are never guarded.
def load_repo_materialize_roots(roots_path):
    try:
        with open(roots_path) as f:
            data = json.load(f)
        roots = [
            r["path"] for r in data.get("roots", [])
            if r.get("scope") == "repo" and "materialize" in r.get("roles", [])
        ]
        return roots or None
    except (OSError, json.JSONDecodeError, KeyError, TypeError):
        return None

managed_roots = load_repo_materialize_roots(roots_file) or [".claude/skills", ".agents/skills"]
if not any(rel.startswith(root.rstrip("/") + "/") for root in managed_roots):
    sys.exit(0)

# Lock treated as text (no YAML parser): managed iff the path appears verbatim.
try:
    with open(lock_path, "r") as f:
        lock_text = f.read()
except OSError:
    sys.exit(0)

if rel not in lock_text:
    sys.exit(0)

parts = rel.split("/")
slug = parts[2] if len(parts) > 2 else rel

msg = (
    f"DevGrid: '{slug}' is a DevGrid-managed skill ({rel}). Local edits here are "
    f"overwritten on the next /devgrid:skills:sync. To propose changes for org review, "
    f"use /devgrid:skills:push instead."
)
print(json.dumps({"additionalContext": msg}))
PY

exit 0
