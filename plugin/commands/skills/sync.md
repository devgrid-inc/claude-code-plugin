---
description: Materialize DevGrid skills (personal + repo by default; --client/--repo to limit)
argument-hint: "[--client | --repo] [--check]"
allowed-tools: mcp__plugin_devgrid_devgrid__*, Read, Write, Edit, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

Sync DevGrid Skills. Arguments: $ARGUMENTS

Follow [`${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md`](${CLAUDE_PLUGIN_ROOT}/docs/plan-apply-playbook.md) for GATHER, ALLOWLIST, APPLY, LOCK, CONFIRM.

**Scope selection** (parse from $ARGUMENTS):
- **Default (no scope flag):** sync **both** — `client` (personal `~/.claude/skills/`) and `repo` (team `.devgrid/` + committed skills).
- `--client`: personal only.
- `--repo`: team repo only.
- `--client --repo` together is equivalent to the default (both).

If `repo` is in the selected scopes but `.devgrid/config.yaml` is absent:
- Default (implicit repo): **skip** repo silently-but-noted — report "Repo not bootstrapped (skipped); run /devgrid:skills:setup to enable team sync." Continue with client.
- Explicit `--repo`: stop and tell the user to run `/devgrid:skills:setup` first.

1. **Telemetry flush** (playbook) — once, before any scope runs.

2. Build the ordered scope list. Run `client` **before** `repo` so the committed `.devgrid/lock.yaml` write is the last file change overall.

For **each** scope in order, run steps 3–9 independently (a failure in one scope does not skip the other; report both outcomes at the end):

3. **GATHER** LocalContext for this scope (repo vs. client gather rules differ — see playbook §1). For `repo`, this includes the playbook's **drift check**: report drifted/missing skills, and in apply mode ask before overwriting (confirmed skills are omitted from `context.lock` so the planner re-emits them).

4. If `--check`: call `devgrid_skills_sync({ scope, context })`, render the plan as a human-readable diff (adds/updates/removes from `operations` + `summary`) and list any drifted/missing repo skills. Do not apply. Move to the next scope.

5. Call `devgrid_skills_sync({ scope, context })`. Handle errors per playbook.

6. **ALLOWLIST** all paths for `planVersion`.

7. **APPLY** each operation in order.

8. **LOCK:** repo scope only — write `.devgrid/lock.yaml` from `nextLock`. Client scope: skip lockfile.

9. **CONFIRM** with `plan_id: planId`, `applied_lock_hash: nextLockHash` (even if `operations` is empty).

10. Report per scope: added/updated/removed from `summary.skillChanges`, labeled **Personal** vs **Repo**. Include `BLOCKED_SKILL` reasons from warnings. Note any skipped scope (e.g. repo not bootstrapped).

11. `RESTART_REQUIRED` or any skill add/remove in **either** scope → ask user to restart Claude Code (once).
