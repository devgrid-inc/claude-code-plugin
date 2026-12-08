---
description: Remove a skill (personal default; --repo for team repo)
argument-hint: "[--repo] <@namespace/name>"
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Write, Edit, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Remove a DevGrid skill. Arguments: $ARGUMENTS

Follow [`${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md`](${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md) when applying a plan.

**Scope:** default `client`. `--repo` removes from committed repo config/skills.

1. **Telemetry flush** (playbook).

2. Parse identifier and `--repo` from $ARGUMENTS.

3. **Client scope (default):**
   - Call `devgrid_skills_remove({ skill })`.
   - On `{ error: { code: "SKILL_IS_REQUIRED" } }`: refuse and explain.
   - On `{ removed, scope: "client" }`: report removed from personal list; run `/devgrid:skills:sync` to delete home-path files. Stop.

4. **Repo scope (`--repo`):**
   - **GATHER** LocalContext.
   - Call `devgrid_skills_remove({ skill, scope: "repo", context })`.
   - **ALLOWLIST** → **APPLY** → **LOCK** → **CONFIRM**.
   - Report cleaned paths.