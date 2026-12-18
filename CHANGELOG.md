# Changelog

## 1.1.2

- Repository: release automation now goes through pull requests, with a secret-scan check and automatic tagging. No plugin behavior changes.

## 1.1.1

- README: added a Privacy and data section (what is sent to DevGrid, what stays local) and a link to the DevGrid Privacy Statement.

## 1.1.0

- Skills commands: setup, sync, list, status, add, remove, pin, push, plus the `devgrid-skills-manager` agent and the skill-authoring skill.
- Personal (client) and team (repo) installs; `sync` detects local edits to managed skills and asks before overwriting.
- Local-only hooks: session-start nudges, a managed-skill edit guard, auto-approved reads of `.devgrid/` metadata, and a local activation spool.
- Multi-tool skill discovery: skills in Cursor and Codex folders are listed as unmanaged and can be adopted by pushing them.
