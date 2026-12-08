#!/usr/bin/env bash
#
# DevGrid SessionStart hook — local nudges only (no MCP network calls).
# Emits additionalContext for telemetry spool flush and client sync reminders.

set -euo pipefail

project_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
home_dir="${HOME:-$HOME}"
messages=()

# Telemetry spool present?
for spool in \
  "${project_dir}/.devgrid/.telemetry-spool.jsonl" \
  "${home_dir}/.devgrid/.telemetry-spool.jsonl"; do
  if [ -f "$spool" ] && [ -s "$spool" ]; then
    messages+=("DevGrid: telemetry spool has pending activations — flush via /devgrid:skills:status or any /devgrid:skills:* command.")
    break
  fi
done

# Repo initialized?
if [ -f "${project_dir}/.devgrid/config.yaml" ]; then
  messages+=("DevGrid repo detected — run /devgrid:skills:sync --repo for team skill updates.")
fi

# Personal skills present in any discover root (incl. other tools like Cursor/Codex)
# — nudge personal sync. Roots come from the shared manifest; fall back to the
# built-in Claude root if the manifest or python is unavailable.
plugin_root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
roots_file="${plugin_root}/.claude-plugin/skill-roots.json"

personal_dirs=""
if command -v python3 >/dev/null 2>&1 && [ -f "$roots_file" ]; then
  personal_dirs="$(python3 -c '
import json, os, sys
try:
    with open(sys.argv[1]) as f:
        data = json.load(f)
except (OSError, json.JSONDecodeError):
    sys.exit(0)
for r in data.get("roots", []):
    if r.get("scope") == "personal" and "discover" in r.get("roles", []):
        print(os.path.expanduser(r.get("path", "")))
' "$roots_file" 2>/dev/null)"
fi
[ -n "$personal_dirs" ] || personal_dirs="${home_dir}/.claude/skills"

found_personal_skill=""
while IFS= read -r dir; do
  [ -n "$dir" ] || continue
  if [ -d "$dir" ] && [ "$(find "$dir" -name 'SKILL.md' 2>/dev/null | head -1)" ]; then
    found_personal_skill=1
    break
  fi
done <<< "$personal_dirs"

if [ -n "$found_personal_skill" ]; then
  messages+=("Personal DevGrid skills present — run /devgrid:skills:sync to check for updates.")
elif [ ! -f "${project_dir}/.devgrid/config.yaml" ]; then
  messages+=("Run /devgrid:login then /devgrid:skills:sync to materialize personal DevGrid skills.")
fi

if [ "${#messages[@]}" -eq 0 ]; then
  exit 0
fi

# Emit additionalContext for the model (hook stdout JSON)
payload=$(printf '%s\n' "${messages[@]}" | python3 -c 'import json,sys; print(json.dumps({"additionalContext": " ".join(sys.stdin.read().splitlines())}))')
printf '%s\n' "$payload"
exit 0