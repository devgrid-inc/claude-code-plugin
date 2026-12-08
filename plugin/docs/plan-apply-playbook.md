# DevGrid Plan/Apply Playbook

*Authoritative apply instructions for every state-changing DevGrid command and the `devgrid-skills-manager` agent.*

This plugin supports **planVersion 1** (repo paths) and **planVersion 2** (home paths). Reject plans with an unknown `planVersion`.

---

## 1. GATHER — build `LocalContext`

Before any planner call (`devgrid_skills_setup`, `devgrid_skills_sync`, `devgrid_skills_add` with `scope:"repo"`, `devgrid_skills_remove` with `scope:"repo"`, pin/unpin, `devgrid_plan`), gather on-disk state:

### Repo scope (`scope: "repo"` or repo-only tools)

1. Read `.devgrid/config.yaml` if present → parse to object, else `null`.
2. Read `.devgrid/lock.yaml` if present → parse to object, else `null`.
3. SHA-256 every DevGrid-managed file on disk:
   - All files under the repo-scope **`materialize`** roots (`.claude/skills/`, `.agents/skills/` — the canonical list is `.claude-plugin/skill-roots.json`) that appear in `lock.skills[].materializedPaths` **or** exist on disk from prior installs. `discover`-only roots (Cursor, Codex, …) are ingestion sources, **not** managed files — never include them here.
   - Any `.devgrid/` files except `.telemetry-spool.jsonl`
4. **Drift check (plugin-side).** The planner does not detect repo-scope drift, so the plugin does. For every `lock.skills[]` entry, hash the file in `materializedPaths` whose path ends in `SKILL.md` and compare with the entry's `contentHash`. Different hash → **drifted** (local edit); file missing → **missing**.
   - `--check`: list drifted/missing skills in the report; change nothing.
   - Apply mode: list them and ask once whether to **overwrite local edits / restore** each. For every skill the user confirms, **omit its entry from `context.lock`** before calling the planner — it then re-emits the skill's `write` op, which replaces the file. Skills the user declines stay in the lock and keep their local edits. Never overwrite a drifted file without that confirmation.
5. Optional: `repoId` = hashed, normalized git remote URL.
6. Set `connectedAgents: ["claude-code"]`.

Pass as `context`:

```json
{
  "repoId": "...",
  "config": { ... } | null,
  "lock": { ... } | null,
  "connectedAgents": ["claude-code"],
  "managedFiles": [{ "path": ".claude/skills/foo/SKILL.md", "hash": "sha256:..." }]
}
```

**Hashing:** run `shasum -a 256 <file>` (macOS/Linux; fall back to `sha256sum`) on the files in one command. Prefix the hex digest with `sha256:`. Do not substitute other tools or skip hashing: an empty `managedFiles` makes drift checks silently pass.

### Client scope (`scope: "client"`)

1. `config: null`, `lock: null`.
2. SHA-256 every file under the personal-scope `materialize` roots (`~/.claude/skills/`, `~/.agents/skills/` per `.claude-plugin/skill-roots.json`; use `~` paths in `managedFiles`). Discover-only roots are not managed here.
3. `connectedAgents: ["claude-code"]`.

---

## 2. PLAN — call the MCP tool

Invoke the appropriate `mcp__plugin_devgrid_devgrid__*` tool with `context` when required.

On `{ error: { code, message, details? } }`:

| code | action |
|------|--------|
| `AUTH_REQUIRED` | Surface verification URL; wait; retry once |
| `MISSING_VARIABLES` | Prompt per `details`; re-call with `variables` |
| `CONFLICT` (409) | Re-gather context; re-plan |
| `PLAN_GONE` (410) | Re-gather context; re-plan silently |
| `SKILL_IS_REQUIRED` | Refuse; explain |
| `FORBIDDEN` / `NOT_FOUND` / `BAD_USER_INPUT` | Surface message + `details` |

---

## 3. ALLOWLIST — validate before any write

Check **every** `operations[].path` before applying anything. On violation: apply **nothing**, call `devgrid_abort({ plan_id: planId, reason: "path_not_allowed" })`, stop and report the path.

Rules: no `..`, no absolute paths (except `~` roots in v2), no symlink escape.

| `planVersion` | allowed roots |
|---------------|---------------|
| **1** | `.devgrid/`, `.claude/skills/`, `.agents/skills/`, `AGENTS.md` (managed-block ops only) |
| **2** | v1 roots **plus** `~/.claude/skills/`, `~/.agents/skills/` |

---

## 4. APPLY — execute operations in order

For each op in `operations` array order:

### `type: "write"`

1. If `expectedPriorHash` present: hash file on disk; mismatch → `devgrid_abort({ plan_id: planId, reason: "hash_mismatch" })`, re-gather, re-plan.
2. Write `content` verbatim (Write tool).
3. Hash written content; if ≠ `contentHash` → `devgrid_abort({ plan_id: planId, reason: "verify_failed" })`, stop.

### `type: "delete"`

1. If `expectedPriorHash` present: verify prior hash; mismatch → abort `hash_mismatch`, re-plan.
2. Delete the file.

### `type: "merge_managed_block"` (reserved — planner may not emit yet)

Replace content between `<!-- devgrid:managed:start id="{sectionId}" -->` … `<!-- devgrid:managed:end id="{sectionId}" -->` in `path`; append if absent.

### `type: "delete_managed_block"` (reserved)

Remove the managed block by `sectionId`.

**Partial failure:** If any op fails for other reasons: STOP, do NOT confirm, report which ops succeeded/failed. User recovers via re-run (plans are idempotent).

Surface warnings: `DRIFT_DETECTED`, `BLOCKED_SKILL`, `WORKFILE_IN_REVIEW`, `FOOTER_ONLY_UPDATE`, `RESTART_REQUIRED`.

---

## 5. LOCK — write lockfile last (repo scope only)

**Skip this step for client scope** (`planVersion: 2` / no repo lockfile).

Serialize `response.nextLock` to `.devgrid/lock.yaml` as YAML matching:

```yaml
version: 1
generatedAt: "<ISO>"
planId: "<uuid>"
skills:
  - name: "@account/slug"
    version: "1.2.3"
    contentHash: "sha256:..."
    materializedPaths: [".claude/skills/slug/SKILL.md"]
managedBlocks: []
```

This write is **always the last file change** before confirm.

Ensure `.devgrid/.gitignore` contains `.telemetry-spool.jsonl` (write if missing).

---

## 6. CONFIRM

```json
devgrid_confirm({
  "plan_id": "<planId>",
  "applied_lock_hash": "<nextLockHash>"
})
```

- Map `planId` → `plan_id`, `nextLockHash` → `applied_lock_hash` (response is camelCase; confirm args are snake_case).
- Call even when `operations: []` (no-op sync).
- On `CONFLICT` / `PLAN_GONE`: re-gather, re-plan, retry.

---

## 7. RESTART

If `summary.skillChanges.added` or `.removed` is non-empty, or a `RESTART_REQUIRED` warning is present:

> Please restart your Claude Code session so new or removed skills take effect.

---

## Telemetry flush (run at start of every `/devgrid:skills:*` command)

1. Check spool files (non-empty):
   - `${project}/.devgrid/.telemetry-spool.jsonl`
   - `~/.devgrid/.telemetry-spool.jsonl`
2. Read all lines as JSON; batch call `devgrid_skills_record_activation({ agent: "claude-code", activations: [...] })`.
3. Truncate each spool file after any **non-error** response. `recorded` may be lower than the number submitted — the server drops entries it cannot resolve to a DevGrid skill (for example a skill DevGrid does not manage), and retrying them can never succeed. A low or zero `recorded` is not a failure. Only keep the spool if the call itself returned an error.

---

## Quick reference

```
GATHER → PLAN(context) → ALLOWLIST → APPLY(ops) → LOCK(repo only) → CONFIRM → RESTART
Client add/remove: PLAN not needed — record intent, then SYNC(scope:client) to materialize
```