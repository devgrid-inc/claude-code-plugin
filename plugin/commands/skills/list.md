---
description: List all locally-installed skills (offline; no auth) and their DevGrid status
allowed-tools: Read, Glob, Bash(shasum:*), Bash(sha256sum:*)
---

List every skill installed on disk and how it relates to DevGrid. **Fully local — no MCP call, no auth, no network.** This is the fast answer to "what skills do I have installed?"

1. **Load skill roots** from the shared manifest `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/skill-roots.json` (Read it — do not hardcode paths here). It lists every place skills live, each with a `tool` (claude, agents, cursor, codex, …), `scope` (personal/repo), `path`, and `roles`. **Discover** all `SKILL.md` files by Globbing `<path>/*/SKILL.md` for every root whose `roles` include `discover` (skip roots that don't resolve). Remember which `tool` and `roles` each hit came from.

2. **Read the repo lock** if `.devgrid/config.yaml` exists: read `.devgrid/lock.yaml` as text (treat as text, do not require a YAML parser — match by string, like `hooks/session-start.sh`). Collect the listed skill names, their `materializedPaths`, and `contentHash` values.

3. **Classify** each discovered skill:
   - **Managed roots** (`roles` includes `materialize` — Claude/agents):
     - **Personal** — under a `~/` root. Client scope keeps no lockfile (playbook §5), so these are simply listed; no tracked/untracked distinction applies.
     - **Repo-tracked** — repo path appears in `lock.skills[].materializedPaths`.
     - **Repo-untracked** — repo skill on disk but absent from the lock (manually added / awaiting setup or push).
   - **Detected roots** (`discover`-only — Cursor, Codex, other tools): DevGrid does not manage these. List them as **detected / unmanaged** and tag with their origin tool. The user can adopt one into DevGrid management by pushing it (`/devgrid:skills:push`); no tracked/untracked/drift analysis applies until then.

4. **Drift (repo-tracked only):** for each tracked skill where the lock carries a `contentHash`, compute the on-disk hash with `shasum -a 256 <path>` and compare. Mismatch → mark **drifted** (local edits not reflected in the lock — a sync would overwrite, or the skill needs a push).

5. **Render** grouped output. For each skill show name (slug), path, and status marks:

   ```
   Personal (~/.claude/skills)
     • <slug>            <path>
   Repo — tracked
     • <slug>  v<version>   <path>        [drifted] (if applicable)
   Repo — untracked
     • <slug>            <path>           ← not in lock
   Detected — other tools (unmanaged)
     • <slug>  (Cursor)   <path>          ← push to adopt into DevGrid
   ```

   If no skills are found in a group, omit the group. If nothing is found at all: "No local skills found. Run /devgrid:skills:sync to materialize skills, or /devgrid:skills:add to add one."

6. **Hints (only when relevant):**
   - Any **drifted**: "Drifted skills: /devgrid:skills:sync will offer to overwrite your local edits with the DevGrid version (it asks first). To keep your changes, use /devgrid:skills:push to propose them."
   - Any **repo-untracked**: "Untracked repo skills can be published with /devgrid:skills:push."
   - Any **detected / unmanaged** (Cursor, Codex, …): "Skills from other tools can be adopted into DevGrid with /devgrid:skills:push — DevGrid then manages, versions, and syncs them."
   - For account-level stats and pending-update previews, point to /devgrid:skills:status and /devgrid:skills:sync --check.
