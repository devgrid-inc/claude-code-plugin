---
description: Show available DevGrid commands
---

Print this DevGrid command reference verbatim (no MCP calls):

Plugin-level:
  /devgrid:login           — authenticate
  /devgrid:logout          — end session
  /devgrid:status          — overall DevGrid state
  /devgrid:help            — this message
  /devgrid:uninstall       — clean up this repo (run BEFORE removing the plugin)

Skills (client-first — personal install is the default):
  /devgrid:skills:setup    — first-time **repo** bootstrap (.devgrid/ + team skills)
  /devgrid:skills:sync     — materialize personal + repo skills (default); --client or --repo to limit; --check for diff only
  /devgrid:skills:list     — list locally-installed skills + status (offline, no auth)
  /devgrid:skills:status   — account Skills summary
  /devgrid:skills:add      — add skill to personal install (default); --repo to commit into this repo
  /devgrid:skills:remove   — remove skill (default: personal); --repo for repo removal
  /devgrid:skills:push     — submit a local skill for org review
  /devgrid:skills:pin      — pin/unpin a repo skill version (--repo required)

Skill (bundled):
  /devgrid:devgrid-skill-authoring — how to author + publish a skill for org review

Docs: https://github.com/devgrid-inc/claude-code-plugin#readme