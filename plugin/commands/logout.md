---
description: End the current DevGrid session and clear the cached OAuth token
allowed-tools: mcp__plugin_devgrid_devgrid__*
---

Log out of DevGrid. Two layers exist — the app session and the OAuth token Claude Code
caches for the MCP transport — but for a **plugin-provided** HTTP MCP server the token is
managed entirely by Claude Code and can only be cleared **interactively via `/mcp`**. No
MCP tool and no `claude mcp` CLI command can purge it (plugin servers aren't in the CLI's
config list). So keep this simple and do not attempt the CLI route.

1. **App session (best effort):** If a `devgrid_logout` tool exists on the MCP, call it to
   end the server-side session. If it returns `UNKNOWN_TOOL`, skip silently — it is not the
   part that matters.

2. **OAuth token (the part that actually logs you out):** Instruct the user to run, in this
   session:

   > **`/mcp` → select the DevGrid server → "Clear authentication"**

   That purges the cached access/refresh token. Do not run or suggest `claude mcp logout` —
   it cannot see plugin servers.

3. Report: "App session ended (if a logout tool was available). To finish, clear the token
   with the `/mcp` step above — then `/devgrid:login` will authenticate fresh." Mention that
   after clearing, the server needs re-authentication before its tools respond again (that
   handshake happens in `/devgrid:login`).
