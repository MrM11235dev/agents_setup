# agents_setup

One-command setup for my local AI agent tooling (Claude Code, Codex, Cursor) and Podman.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/install.sh | bash
```

This downloads the scripts in [`bin/`](bin/) to a temp folder and runs them in order:

1. [`setup_podman.sh`](bin/setup_podman.sh) – starts the Podman machine, logs in to `images.paas.redhat.com`, pulls the `core_mosaic` image and tags it `mosaic:lab`.
2. [`agents_and_tools.sh`](bin/agents_and_tools.sh) – installs and configures, for Claude, Codex and Cursor:
   - Snowflake MCP, Google Workspace MCP and custom tools
   - UI/UX Pro Max
   - Archify
   - RTK
   - codebase-memory-mcp
   - ponytail plugin (Claude and Codex)
   - then runs [`index_projects.sh`](bin/index_projects.sh) to index every git repo under `/Volumes/manoj_ssd/Projects` with codebase-memory-mcp.

The install stops at the first failing step.

## Prerequisites

- macOS with [Homebrew](https://brew.sh), `curl`, Node.js (`npm`/`npx`) and [Podman](https://podman.io)
- `claude`, `codex` and `cursor-agent` CLIs installed and on `PATH`
- The SSD mounted at `/Volumes/manoj_ssd`, containing:
  - `Projects/Manoj/mcp_tools/{snowflake,google_workspace}/install.sh`
  - `Projects/Manoj/custom-tools/install.sh`
  - `GDrive Sync/Manoj/System Setting/Keys/imagepaas_key/auth.txt` (Podman registry token)

## Run a single script

Clone the repo and run any script directly:

```bash
git clone git@github.com:MrM11235dev/agents_setup.git
cd agents_setup
bash bin/index_projects.sh   # e.g. re-index all projects
```
