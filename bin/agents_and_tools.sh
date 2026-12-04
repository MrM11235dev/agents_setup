#!/bin/bash

set -euo pipefail

ssd_path="/Volumes/manoj_ssd"
project_dir="$ssd_path/Projects"

### Creating a standard echo function with new line at the start and the end of the echo string
start_echo() {
    echo ""
    echo "###@@@ $1...!!!"
    echo ""
}

###########################################################################

export PATH="$HOME/.local/bin:$PATH"

start_echo "Checking that Claude, Codex and Cursor CLIs are installed"
missing=0
for cli in claude codex cursor-agent; do
    if command -v "$cli" >/dev/null 2>&1; then
        echo "Found $cli: $(command -v "$cli")"
    else
        echo "Missing $cli" >&2
        missing=1
    fi
done
[ "$missing" -eq 0 ] || { echo "Install the missing CLIs and rerun." >&2; exit 1; }


start_echo "Exporting the bin files to path for MCP/Plugins/Tools Setup"

sleep 1

start_echo "Setting up MCPs to all the tools"

mcp_path="$project_dir/Manoj/mcp_tools"

start_echo "Installing Snowflake MCP"
bash "$mcp_path/snowflake/install.sh"

sleep 1

start_echo "Installing Google Workspace MCP"
bash "$mcp_path/google_workspace/install.sh"

start_echo "Installing Custom Tools"
bash "$project_dir/Manoj/custom-tools/install.sh"

###########################################################################

start_echo "Installing the Lazy Coding via Marketplace addition"
claude plugin marketplace add DietrichGebert/ponytail
sleep 1
claude plugin install --scope user ponytail@ponytail
sleep 1
codex plugin marketplace add DietrichGebert/ponytail
sleep 1
codex plugin add ponytail@ponytail
start_echo "Lazy coding is installed for Claude and Codex via Marketplace"

###########################################################################

start_echo "Installing UI/Ux Pro"
npm install -g ui-ux-pro-max-cli
sleep 1
uipro init --ai claude --global
sleep 1
uipro init --ai cursor --global
sleep 1
uipro init --ai universal --global
sleep 1
start_echo "UI/UX Pro Installed"

###########################################################################

start_echo "Installing Archify"
npx -y skills add tt-a1i/archify --skill archify --agent claude-code --global --copy --yes
sleep 1
npx -y skills add tt-a1i/archify --skill archify --agent cursor --global --copy --yes
sleep 1
npx -y skills add tt-a1i/archify --skill archify --agent codex --global --copy --yes
sleep 1
start_echo "Archify Installed"

###########################################################################

start_echo "Installing RTK"
brew install rtk
sleep 1
rtk init -g --agent claude --auto-patch
sleep 1
rtk init -g --codex
sleep 1
rtk init -g --agent cursor --auto-patch

start_echo "RTK Installed Successfully"

###########################################################################

start_echo "Installing the Codebase Intelligence"
curl -fsSL https://raw.githubusercontent.com/DeusData/codebase-memory-mcp/main/install.sh | bash
start_echo "Codebase Intelligence Successfull"

bash "$(dirname "$0")/index_projects.sh"
###########################################################################
