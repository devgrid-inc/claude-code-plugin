---
description: Show Skills account summary and repo hints
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Show Skills status.

1. **Telemetry flush** (playbook).

2. Call `devgrid_skills_status`. Handle `AUTH_REQUIRED`.

3. Format account-level stats:
   - Skills available: {skills_available}
   - Enabled for my agents: {enabled_for_my_agents}
   - Awaiting review (catalog): {awaiting_review}
   - My drafts in review: {drafts_in_review}

4. **Repo state (local):**
   - If `.devgrid/config.yaml` exists: read lock if present; list skills from `lock.skills[]` with versions and `materializedPaths`.
   - If absent: "Repo not bootstrapped."

5. **Pending changes (optional):** If repo initialized, GATHER LocalContext and call `devgrid_skills_sync({ scope: "repo", context })` — if operations non-empty, list planned adds/updates/removes without applying. Same for client scope with `scope: "client"` if user has `~/.claude/skills/` files or wants personal sync preview.

6. Hint: "Run /devgrid:skills:sync to materialize both personal + repo skills · add --client or --repo to limit."