# DevGrid for Claude Code

The `devgrid` plugin connects Claude Code to [DevGrid](https://devgrid.io). It registers DevGrid's MCP server and adds `/devgrid:*` commands for managing your organization's agent skills.

Skills is the first capability area; more will follow.

## Install

```
claude plugin marketplace add devgrid-inc/claude-code-plugin
claude plugin install devgrid@devgrid
```

Restart Claude Code, then run `/mcp` and authenticate the `devgrid` server. Run `/devgrid:login` to confirm you're signed in.

Personal skills: `/devgrid:skills:add` then `/devgrid:skills:sync`. Team repo: `/devgrid:skills:setup` first.

To update: `claude plugin marketplace update devgrid`.

## Commands

| Command | What it does |
|---|---|
| `/devgrid:login` | Check your sign-in |
| `/devgrid:logout` | End your session |
| `/devgrid:status` | Account and repo status |
| `/devgrid:help` | Command list |
| `/devgrid:uninstall` | Remove DevGrid files from a repo (run before uninstalling the plugin) |
| `/devgrid:skills:setup` | Set up DevGrid skills in a repo (`.devgrid/` and team skills) |
| `/devgrid:skills:sync` | Install personal and repo skills; `--client` / `--repo` to limit, `--check` for a dry run |
| `/devgrid:skills:list` | List locally installed skills (offline) |
| `/devgrid:skills:status` | Skills counts for your account |
| `/devgrid:skills:add` | Add a skill (personal by default; `--repo` for the team) |
| `/devgrid:skills:remove` | Remove a skill |
| `/devgrid:skills:pin` | Pin or unpin a repo skill version |
| `/devgrid:skills:push` | Submit a local skill for org review |

The `devgrid-skills-manager` agent handles the same flows in natural language, and `/devgrid:devgrid-skill-authoring` guides writing a new skill.

## How it works

The plugin is prompts and hooks only. DevGrid's server returns a plan; Claude applies it to your files using its normal file tools, so you approve file changes as usual. Local edits to a DevGrid-managed skill are detected, and `sync` asks before overwriting them.

Hooks are local-only and make no network calls:
- Session start: a short note when skills are available to sync.
- Edit guard: a warning (never a block) when you edit a DevGrid-managed skill.
- Read of `.devgrid/` metadata is auto-approved. Writes and other paths still prompt.
- Skill reads are recorded to a local spool and sent to DevGrid the next time you run a `/devgrid:skills:*` command.

## Reducing permission prompts

Plugins can't bundle a permission allowlist yet. To skip prompts for the DevGrid tools, add this to `.claude/settings.json` (project) or `~/.claude/settings.json`:

```json
{
  "permissions": {
    "allow": ["mcp__plugin_devgrid_devgrid__*"]
  }
}
```

Leave `Write` and `Edit` out if you want to keep approving the file changes that `sync`, `setup` and `add` apply.

## Known limits

- Activation tracking records explicit reads of `SKILL.md` for DevGrid-managed skills; skills loaded automatically may not be counted.
- Repo-scope drift is detected by the plugin; the server does not report it.

## Privacy and data

- **Account and skills:** commands talk to the DevGrid MCP server (`https://api.devgrid.io/mcp` by default) using your DevGrid login. Skill names, versions and content hashes are exchanged to plan installs; skills you choose to push are uploaded for review.
- **Skill-read telemetry:** a hook records when you open a DevGrid-managed `SKILL.md`. It stores the file path, session ID and timestamp in a local file (`.devgrid/.telemetry-spool.jsonl`). That file is sent to DevGrid the next time you run a `/devgrid:skills:*` command, then cleared. Nothing is sent in the background, and nothing is recorded for files that aren't skills.
- **Local-only:** hooks never make network calls and never read your credentials. The plugin does not send your source code.
- See the [DevGrid Privacy Statement](https://www.devgrid.io/privacy/) for how DevGrid handles your data.

## Support

Open an issue in this repository, or contact your DevGrid administrator.

## License

MIT. See [LICENSE](LICENSE).
