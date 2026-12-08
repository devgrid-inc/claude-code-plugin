---
name: devgrid-skill-authoring
description: Use when authoring a new Claude Code skill to publish through DevGrid — covers SKILL.md frontmatter conventions, directory layout, secrets hygiene, and the author → push → org-review flow.
---

# Authoring a DevGrid skill

Guidance for writing a skill locally and getting it into your org's governed catalog
via DevGrid. Use this when the user wants to create, structure, or publish a skill.

## 1. Where the skill lives

A skill is a directory containing a `SKILL.md`, under one of:

- `~/.claude/skills/<slug>/SKILL.md` — **personal** (just you).
- `.claude/skills/<slug>/SKILL.md` — **repo** (committed, shared with the team).

The directory name is the skill **slug** (kebab-case). Start personal while iterating;
publish via DevGrid when it's ready for others.

DevGrid also **detects** skills authored in other tools — Cursor (`~/.cursor/skills/`),
Codex (`~/.codex/skills/`), and the `.agents/skills/` convention. It lists them as
*unmanaged*; run `/devgrid:skills:push` to **adopt** one into DevGrid (it then materializes
into the managed Claude/agents roots and is versioned + synced like any DevGrid skill). The
full, authoritative list of discovered/managed locations lives in
`.claude-plugin/skill-roots.json` — add a tool there to extend detection.

## 2. SKILL.md frontmatter

YAML frontmatter, then a Markdown body:

```markdown
---
name: my-skill                     # kebab-case; matches the directory slug
description: Use when <trigger> — <what it does>. Write the description so the model
  can tell from it ALONE whether to invoke the skill: lead with the trigger condition.
allowed-tools: Read, Grep, Glob    # optional; omit to inherit the full session toolset
---

# My skill

Concrete, imperative instructions for the model...
```

- **`name`** (required) — kebab-case, matches the slug.
- **`description`** (required) — the single most important field: it's all the model
  sees when deciding whether to activate. Lead with *when* to use it, then *what* it
  does. Be specific about triggers; avoid generic phrasing.
- **`allowed-tools`** (optional) — tightest set the skill needs. Omit to inherit all
  session tools. Scope it down for read-only or narrow skills.

## 3. Body conventions

- Write imperative instructions to the model, not prose about the skill.
- Keep it focused on one job; prefer numbered steps for multi-step flows.
- Reference files by relative path. Bundle helper files in the skill directory and
  point to them rather than inlining large blobs.
- Match the altitude of the surrounding skills — concise, actionable, no filler.

## 4. Secrets hygiene (important before publishing)

`devgrid_skills_push` scans content and **rejects** drafts containing secrets
(returns `BAD_USER_INPUT` with `secretsFound`). Before publishing:

- No API keys, tokens, passwords, or private endpoints in `SKILL.md` or bundled files.
- Use placeholders (`<YOUR_API_KEY>`) and read real values from the environment.
- Keep internal hostnames / customer data out of examples.

## 5. Publish for org review

When the skill is ready:

1. Run `/devgrid:skills:push <path-to-SKILL.md>` (omit the path to pick from a list of
   your personal and repo skills). Add `--notes "<context for reviewers>"` if helpful.
2. DevGrid creates a **draft in review** and returns `draft_id`, `state`, plus
   `suggested_permissions` and `suggested_description` — fold those suggestions back in
   if they improve the skill.
3. Re-running push on the same path **updates** the existing draft (dedup by path +
   account) — iterate freely; no plan/confirm cycle.
4. Once approved in the catalog, teammates get it via `/devgrid:skills:add` +
   `/devgrid:skills:sync` (or `/devgrid:skills:setup` for a repo).

## 6. Quick checklist

- [ ] Directory slug == frontmatter `name`, kebab-case.
- [ ] `description` leads with the trigger and is specific enough to self-select.
- [ ] `allowed-tools` scoped (or intentionally omitted).
- [ ] No secrets or internal data anywhere in the skill.
- [ ] Verified locally (run `/devgrid:skills:list` to confirm it's detected), then
      `/devgrid:skills:push`.
