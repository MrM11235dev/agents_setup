# agents_setup

One-command setup for my local AI agent tooling (Claude Code, Codex, Cursor, Cline).

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/install.sh | bash
```

This downloads the scripts in [`bin/`](bin/) to a temp folder and runs [`agents_and_tools.sh`](bin/agents_and_tools.sh), which installs and configures, for Claude, Codex, Cursor and Cline (global scope):

- Snowflake MCP, Google Workspace MCP and custom tools
- UI/UX Pro Max
- Archify
- RTK
- codebase-memory-mcp
- ponytail (plugin for Claude and Codex; skills for Cursor and Cline)

It then runs [`index_projects.sh`](bin/index_projects.sh) to index every git repo under `/Volumes/manoj_ssd/Projects` with codebase-memory-mcp.

The install stops at the first failing step.

## Prerequisites

- macOS with [Homebrew](https://brew.sh), `curl`, and Node.js (`npm`/`npx`)
- `claude`, `codex` and `cursor-agent` CLIs installed and on `PATH`
- The SSD mounted at `/Volumes/manoj_ssd`, containing:
  - `Projects/Manoj/mcp_tools/{snowflake,google_workspace}/install.sh`
  - `Projects/Manoj/custom-tools/install.sh`

## Run a single script

Clone the repo and run any script directly:

```bash
git clone git@github.com:MrM11235dev/agents_setup.git
cd agents_setup
bash bin/index_projects.sh   # e.g. re-index all projects
```
