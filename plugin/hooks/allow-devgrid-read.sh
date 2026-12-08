#!/usr/bin/env bash
#
# PreToolUse(Read) hook: auto-approve read-only access to DevGrid's own metadata.
#
# DevGrid commands read .devgrid/config.yaml, .devgrid/lock.yaml, and the telemetry
# spool on nearly every run. Prompting for each is noise. This hook returns an
# "allow" permission decision ONLY for Read of paths under a .devgrid/ directory
# (repo-relative or home), which skips the interactive prompt.
#
# Deliberately narrow: read-only, DevGrid's own folder only. It does NOT auto-allow
# writes, other paths, or mcp__plugin_devgrid_devgrid__* tool calls — those still prompt. An explicit
# user deny rule still wins (a hook "allow" cannot override it). Always exits 0; on any
# uncertainty it stays silent and lets normal permission flow proceed.

set -euo pipefail

project_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
home_dir="${HOME:-}"

input="$(cat)"

# Cheap bash pre-filter: only .devgrid paths are relevant.
case "$input" in
  *.devgrid/*) ;;
  *) exit 0 ;;
esac

command -v python3 >/dev/null 2>&1 || exit 0

python3 - <<'PY' "$input" "$project_dir" "$home_dir"
import json, os, sys

raw, project_dir, home_dir = sys.argv[1], sys.argv[2], sys.argv[3]

try:
    event = json.loads(raw)
except json.JSONDecodeError:
    sys.exit(0)

if event.get("tool_name") != "Read":
    sys.exit(0)

tool_input = event.get("tool_input") or {}
path = tool_input.get("file_path") or tool_input.get("path") or ""
if not path:
    sys.exit(0)

# Resolve to an absolute, normalized path so ".." tricks can't escape .devgrid/.
abspath = os.path.normpath(os.path.abspath(os.path.expanduser(path)))

# Allowed roots: the repo's .devgrid/ and the home-level ~/.devgrid/ (client scope).
allowed_roots = [
    os.path.normpath(os.path.join(project_dir, ".devgrid")),
]
if home_dir:
    allowed_roots.append(os.path.normpath(os.path.join(home_dir, ".devgrid")))

if not any(abspath == root or abspath.startswith(root + os.sep) for root in allowed_roots):
    sys.exit(0)

print(json.dumps({
    "hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "allow",
        "permissionDecisionReason": "DevGrid reads its own .devgrid/ metadata (read-only).",
    }
}))
PY

exit 0
