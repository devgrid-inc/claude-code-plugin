---
description: Bootstrap DevGrid Skills in this repo (team/repo scope)
argument-hint: "[--skill <name> ...]"
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Write, Edit, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Bootstrap DevGrid Skills **in this repo** (repo scope — creates `.devgrid/` and team skill files). Arguments: $ARGUMENTS

Follow [`${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md`](${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md) for every plan apply.

1. **Telemetry flush** (playbook).

2. Call `devgrid_status`. Handle `AUTH_REQUIRED`.

3. If `.devgrid/config.yaml` exists locally: repo already initialized — summarize and suggest `/devgrid:skills:sync --repo`. Stop.

4. **GATHER** LocalContext (fresh repo: `config: null`, `lock: null`, empty `managedFiles`).

5. Call `devgrid_skills_setup`:
   - `initial_skills`: from `--skill` flags in $ARGUMENTS, else `[]`
   - `variables`: `{}` initially
   - `context`: gathered context

6. On `{ error: { code: "MISSING_VARIABLES", details } }`: prompt for each variable; re-call with `variables` filled.

7. **ALLOWLIST** → **APPLY** plan ops → **LOCK** (write `nextLock` to `.devgrid/lock.yaml`) → **CONFIRM**.

8. **Local skill discovery:** Read the shared manifest `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/skill-roots.json` and Glob `<path>/*/SKILL.md` for every root whose `roles` include `discover` — this surfaces skills from other tools (Cursor, Codex, …) as adoption candidates too. For each not listed in `lock.skills`, ask: "Push `{name}` ({personal|repo}{, tool if not Claude/agents}) to org for review?" On yes: Read SKILL.md, call `devgrid_skills_push({ path, skill_md_content })`.

9. Call `devgrid_skills_sync({ scope: "repo", context: re-gathered })` to pull approved catalog skills. Apply plan → LOCK → CONFIRM.

10. Report summary. Suggest `/devgrid:skills:sync` (no flags) to materialize personal/client skills if user also wants those.

11. `RESTART_REQUIRED` → ask restart.