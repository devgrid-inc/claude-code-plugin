---
description: Pin or unpin a repo skill version
argument-hint: "--repo <@namespace/name> [--version <version> | --unpin]"
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Write, Edit, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Pin or unpin a **repo** skill version. Arguments: $ARGUMENTS

Repo scope only (client pin is not yet supported). Follow [`${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md`](${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md).

1. **Telemetry flush** (playbook).

2. Require `--repo` and a skill identifier. If missing, explain pin only applies to repo commits.

3. **GATHER** LocalContext.

4. If `--unpin`: `devgrid_skills_unpin({ skill, context })`. Else: `devgrid_skills_pin({ skill, version, context })`.

5. **ALLOWLIST** → **APPLY** → **LOCK** → **CONFIRM**.

6. Report new pin state.