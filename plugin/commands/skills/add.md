---
description: Add a skill (personal default; --repo to commit into this repo)
argument-hint: "[--repo] <@namespace/name> [--version <version>]"
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Write, Edit, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Add a DevGrid skill. Arguments: $ARGUMENTS

Follow [`${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md`](${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md) when applying a plan.

**Scope:** default `client` (records intent server-side; materialize via sync). `--repo` applies immediately into this repo.

1. **Telemetry flush** (playbook).

2. Parse skill identifier and optional `--version` from $ARGUMENTS. Detect `--repo`.

3. If no identifier: call `devgrid_skills_list_catalog`, present choices, ask user.

4. **Client scope (default):**
   - Call `devgrid_skills_add({ skill, version })` — no `scope`, no `context`.
   - On success `{ added: true, scope: "client", ... }`: report skill recorded; tell user to run `/devgrid:skills:sync` to materialize into `~/.claude/skills/`. Stop.

5. **Repo scope (`--repo`):**
   - **GATHER** LocalContext.
   - Call `devgrid_skills_add({ skill, version, scope: "repo", context })`.
   - **ALLOWLIST** → **APPLY** → **LOCK** → **CONFIRM**.
   - Report materialized paths. `RESTART_REQUIRED` → ask restart.