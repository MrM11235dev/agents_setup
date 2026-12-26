# agents_setup

One-command setup for my local AI agent tooling (Claude Code, Codex, Cursor, Cline).

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/install.sh | bash
```

It first shows a menu to pick the agents (Claude, Codex, Cursor, Cline): Nothing is selected by default. Up/Down to move, Left/Right to switch between Accept and Exit, Space to toggle, then Enter (or **Accept**) to install, or **Exit** to quit. Accepting with no agent selected exits without installing. To skip the menu, preset the list:

```bash
curl -fsSL https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/install.sh | AGENTS="claude cline" bash
```

This downloads the scripts in [`bin/`](bin/) to a temp folder and runs [`agents_and_tools.sh`](bin/agents_and_tools.sh), which installs and configures, globally for the selected agents:

- Snowflake MCP, Google Workspace MCP and MCP Stack
- UI/UX Pro Max
- Archify
- RTK
- codebase-memory-mcp
- ponytail (plugin for Claude, Codex and Copilot; skills for Cursor and Cline)
- Superpowers (plugin for Claude; one shared skills copy in `~/.agents/skills` for Codex, Cursor, Cline and Copilot)
- ECC, limited to the `python-patterns`, `python-testing` and `ecc-security-review` skills

Along the way it runs [`index_projects.sh`](bin/index_projects.sh) to index every git repo under `/Volumes/manoj_ssd/Projects` with codebase-memory-mcp.

Last, it installs [`agent-stack.md`](bin/agent-stack.md), the one instruction file that tells every agent which tool to use for which job, into `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.copilot/copilot-instructions.md`, `~/.cline/rules/` and, through a `sessionStart` hook, Cursor. Edit that file to change the routing; rerunning replaces its marked block and keeps the rest of each file.

The install stops at the first failing step.

## Prerequisites

- macOS with [Homebrew](https://brew.sh), `curl`, and Node.js (`npm`/`npx`)
- `claude`, `codex` and `cursor-agent` CLIs installed and on `PATH`
- The SSD mounted at `/Volumes/manoj_ssd`, containing:
  - `Projects/Manoj/mcp_tools/{snowflake,google_workspace,mcp_stack}/install.sh`

## Run a single script

Clone the repo and run any script directly:

```bash
git clone git@github.com:MrM11235dev/agents_setup.git
cd agents_setup
bash bin/index_projects.sh   # e.g. re-index all projects
```
