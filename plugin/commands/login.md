---
description: Authenticate with DevGrid (or re-authenticate)
allowed-tools: mcp__plugin_devgrid_devgrid__*
---

Authenticate with DevGrid.

1. Call `devgrid_status`.
   - If `authenticated: true`: report "Already logged in as {user.email}." Add: "To switch
     accounts or force a fresh token, run `/devgrid:logout` first — the cached OAuth token is
     reused until cleared." Stop.
   - If `{ error: { code: "AUTH_REQUIRED", ... } }` (or legacy flat `AUTH_REQUIRED`) **with a
     `verification_url`**: the server is reachable and just wants a browser confirmation —
     surface `error.details.verification_url` / `verification_url` on its own line: "Open this
     URL to authenticate with DevGrid: {url}". Go to step 3.
   - If the call **fails to reach the tool at all** — the DevGrid MCP tools are unavailable /
     not registered (typical right after `/devgrid:logout` cleared the token, so the server
     now needs re-authentication): do **not** poll, retry, or re-search for the tool. Go to
     step 2.

2. **Interactive re-auth (server needs authentication):** Instruct the user, in this session:

   > **`/mcp` → select the DevGrid server → "Authenticate"** — complete the browser flow.

   Then ask them to say when it's done. Do not loop calling `devgrid_status` in the meantime.

3. After the user confirms authentication, call `devgrid_status` **once**.

4. On success, report: "Logged in as {user.email} · capabilities: {capabilities joined}."
   If it still reports unauthenticated, point back to the `/mcp` → Authenticate step once
   rather than retrying in a loop.

5. If multi-account selection is needed and the MCP exposes `devgrid_set_active_account`, ask
   which account and call it — this switches accounts **without** a token purge. (Auth-layer
   tool — verify against live MCP.)

Do NOT call `devgrid_logout` during login.
