---
description: Publish a locally-authored skill for org review
argument-hint: "<path-to-skill> [--notes <message>]"
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Glob
---

Publish a local skill for governance review. Arguments: $ARGUMENTS

1. **Telemetry flush** (playbook).

2. Parse path and optional `--notes` from $ARGUMENTS. If absent, **read the shared manifest `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/skill-roots.json`** and Glob `<path>/*/SKILL.md` for every root whose `roles` include `discover`. This includes skills authored in other tools (Cursor `~/.cursor/skills`, Codex `~/.codex/skills`, …) — pushing one is how the user **adopts** it into DevGrid management. Let the user pick, labeling each candidate by its origin (**personal**/**repo**, and the tool name when it's not Claude/agents, e.g. "foo (Cursor, personal)").

3. Verify path contains `SKILL.md`. Read its content.

4. Call `devgrid_skills_push({ path, skill_md_content, notes })`. Handle `AUTH_REQUIRED` and `{ error: { code: "BAD_USER_INPUT", details: { secretsFound } } }` — surface secrets to user.

5. Report: draft_id, state, suggested_permissions, suggested_description.

6. Note: re-running updates the existing draft (dedup by path + account). No plan/confirm cycle.