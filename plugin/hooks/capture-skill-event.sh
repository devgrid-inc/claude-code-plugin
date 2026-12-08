#!/usr/bin/env bash
#
# Skill-activation CAPTURE harness (Stage A).
#
# Wired to PreToolUse(matcher: Skill) and UserPromptExpansion. Its only job today is
# to capture the raw hook payloads for those two events so we can learn their exact
# JSON shape (undocumented at time of writing) before building a real recorder.
#
# DISABLED by default: does nothing unless DEVGRID_CAPTURE=1 is set in the environment.
# When enabled it appends one raw-stdin line per event to:
#   ~/.devgrid/.skill-capture.jsonl
#
# No network, no credentials, never blocks. Always exits 0.
#
# Stage B (follow-up): once the payload field names are known from a capture session,
# replace this with a recorder that writes normalized activation entries to the
# telemetry spool (.telemetry-spool.jsonl), keyed on skill name + trigger, and retire
# the Read-based proxy in record-activation.sh.

set -euo pipefail

# Off unless explicitly enabled.
[ "${DEVGRID_CAPTURE:-}" = "1" ] || exit 0

home_dir="${HOME:-}"
[ -n "$home_dir" ] || exit 0

input="$(cat)"

# Best-effort append; never fail the tool/prompt on a capture problem.
{
  mkdir -p "${home_dir}/.devgrid" 2>/dev/null
  printf '%s\n' "$input" >> "${home_dir}/.devgrid/.skill-capture.jsonl"
} 2>/dev/null || true

exit 0
