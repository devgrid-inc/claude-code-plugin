---
description: Show overall DevGrid status
allowed-tools: mcp__plugin_devgrid_devgrid__*
---

Show overall DevGrid status.

1. Call `devgrid_status`. On `{ error: { code: "AUTH_REQUIRED" } }`, surface the verification URL, wait, retry once.
2. Format:
   - Authenticated as: {user.email}
   - Capabilities: {capabilities[]}
   - Skills (account): {per_capability_status.skills.skills_available} available · {per_capability_status.skills.enabled_for_my_agents} enabled for my agents · {per_capability_status.skills.drafts_in_review} drafts in review
3. Check locally whether `.devgrid/config.yaml` exists in the project:
   - If yes: "This repo has DevGrid Skills initialized."
   - If no: "This repo is not bootstrapped — run /devgrid:skills:setup for team repo skills."
4. Hint: "Run /devgrid:skills:status for Skills detail · /devgrid:skills:sync to materialize personal + repo skills (default); --client or --repo to limit."