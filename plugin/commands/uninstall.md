---
description: Remove all DevGrid-managed files from this repo
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Write, Edit, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Clean DevGrid-managed content from the current repo. **Run BEFORE `claude plugin uninstall devgrid`.**

Follow [`${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md`](${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md) for the full apply loop.

1. Warn: "This deletes .devgrid/, materialized skills in .claude/skills/ and .agents/skills/, and DevGrid blocks in AGENTS.md. Continue?" Wait for explicit confirmation.

2. **Telemetry flush** (playbook).

3. **GATHER** LocalContext (repo scope).

4. Call `devgrid_plan({ intent: { type: "remove_all" }, context })`.

5. **ALLOWLIST** → **APPLY** all ops → **LOCK** → **CONFIRM**.

6. Report files removed. Note: server-side install records persist for audit.

7. Tell user: "Now run `claude plugin uninstall devgrid` to remove the plugin."