# agents_setup

Install shared tools and instructions for Claude Code, Codex, Cursor, Cline and GitHub Copilot CLI on macOS.

## Install

Run the installer from this checkout to use the current branch, including uncommitted changes.

```bash
bash install.sh
```

Use Up/Down to move, Space to toggle an agent and Enter to accept. Left/Right switches between Accept and Exit. Nothing is selected by default. Accepting an empty list stops the installer.

To skip the menu, supply a space-separated list of agents.

```bash
AGENTS="claude codex cursor cline copilot" bash install.sh
```

The piped command downloads the version published on `main`. Feature branches should use the local command above.

```bash
curl -fsSL https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/install.sh | AGENTS="claude cline" bash
```

## Prerequisites

- macOS with Homebrew, Git, curl, shasum and Node.js with npm and npx
- Selected clients installed and on PATH (`claude`, `codex`, `cursor-agent` or `copilot`). Cline uses the extension. Cursor also needs `jq`.
- The SSD mounted at `/Volumes/manoj_ssd` with readable `install.sh` files under `Projects/Manoj/mcp_tools/{snowflake,google_workspace,mcp_stack}/`

## What changes

[The installer](bin/agents_and_tools.sh) checks prerequisites and installs the following for selected agents.

- Snowflake MCP, Google Workspace MCP and MCP Stack
- UI/UX Pro Max, Archify, RTK and codebase-memory-mcp
- Ponytail as a plugin for Claude Code, Codex and Copilot or as skills for Cursor and Cline
- Superpowers as the official Claude Code plugin or shared skills for Codex, Cursor, Cline and Copilot
- Three ECC skills only, `python-patterns`, `python-testing` and `ecc-security-review`. The last is renamed to distinguish it from Claude Code's built-in security review.

Clients sharing `~/.agents/skills` can discover the same skills even if only one was selected. Existing plugins and older skills are left in place. [Project indexing](bin/index_projects.sh) covers Git repositories under `/Volumes/manoj_ssd/Projects`. Run `bash bin/index_projects.sh` separately to reindex.

## Shared instructions

Edit [bin/agent-stack.md](bin/agent-stack.md) once, rerun the installer and restart selected clients.

| Client | Instructions |
|---|---|
| Claude Code | `~/.claude/CLAUDE.md` |
| Codex | `~/.codex/AGENTS.md` |
| Cursor | `~/.cursor/AGENT_STACK.md` via a sessionStart hook in `~/.cursor/hooks.json` |
| Cline | `~/.cline/rules/agent-stack.md` |
| Copilot CLI | `~/.copilot/copilot-instructions.md` |

Keep personal instructions outside the `agent-stack:start` and `agent-stack:end` comments. Reruns replace the marked section and preserve surrounding text. The original unmodified standalone Cursor and Cline guide is migrated automatically. If markers are damaged or duplicated, repair them before retrying. Each file is replaced individually. A failure stops the install and leaves earlier steps in place.

## Test

```bash
bash tests/test_installation.sh
```

The offline test uses temporary homes and stand-ins for external installers. It exercises all 31 selections, local and piped installation, reruns, configuration preservation and error handling. It requires Bash and jq.
