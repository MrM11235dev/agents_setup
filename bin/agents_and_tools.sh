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

start_echo "Exporting the bin files to path for MCP/Plugins/Tools Setup"

export PATH="$HOME/.local/bin:$PATH"

# Space-separated agents picked in install.sh; all of them when this script is run directly.
AGENTS="${AGENTS:-claude codex cursor cline copilot}"
want() { [[ " $AGENTS " == *" $1 "* ]]; }

start_echo "Checking that the selected agent CLIs are installed ($AGENTS)"
missing=0
for agent in $AGENTS; do
    case $agent in
        claude) cli=claude ;;
        codex) cli=codex ;;
        cursor) cli=cursor-agent ;;
        copilot) cli=copilot ;;
        *) continue ;; # Cline is a VS Code extension, no CLI to check
    esac
    if command -v "$cli" >/dev/null 2>&1; then
        echo "Found $cli: $(command -v "$cli")"
    else
        echo "Missing $cli" >&2
        missing=1
    fi
done
[ "$missing" -eq 0 ] || { echo "Install the missing CLIs and rerun." >&2; exit 1; }

sleep 1

###########################################################################

# Pass AGENTS as args so the installers skip their own agent menu.
start_echo "Setting up MCPs to all the tools"

mcp_path="$project_dir/Manoj/mcp_tools"

start_echo "Installing Snowflake MCP"
bash "$mcp_path/snowflake/install.sh" $AGENTS # unquoted: one arg per agent

sleep 1

start_echo "Installing Google Workspace MCP"
bash "$mcp_path/google_workspace/install.sh" $AGENTS

sleep 1

start_echo "Installing MCP Stack"
bash "$mcp_path/mcp_stack/install.sh" $AGENTS

###########################################################################

start_echo "Installing the Lazy Coding (ponytail)"
if want claude; then
    claude plugin marketplace add DietrichGebert/ponytail
    sleep 1
    claude plugin install --scope user ponytail@ponytail
    sleep 1
fi
if want codex; then
    codex plugin marketplace add DietrichGebert/ponytail
    sleep 1
    codex plugin add ponytail@ponytail
    sleep 1
fi
if want copilot; then
    # copilot errors on re-add/re-install, so remove any previous install first
    if copilot plugin list 2>/dev/null | grep -q 'ponytail'; then
        copilot plugin uninstall ponytail@ponytail
        sleep 1
    fi
    if copilot plugin marketplace list 2>/dev/null | grep -q '• ponytail '; then
        copilot plugin marketplace remove ponytail
        sleep 1
    fi
    copilot plugin marketplace add DietrichGebert/ponytail
    sleep 1
    copilot plugin install ponytail@ponytail
    sleep 1
fi
# Cursor and Cline have no plugin marketplace; install ponytail's skills instead
if want cursor; then
    npx -y skills add DietrichGebert/ponytail --skill '*' --agent cursor --global --copy --yes
    sleep 1
fi
if want cline; then
    npx -y skills add DietrichGebert/ponytail --skill '*' --agent cline --global --copy --yes
    sleep 1
fi
start_echo "Lazy coding is installed"

###########################################################################

start_echo "Installing UI/Ux Pro"
npm install -g ui-ux-pro-max-cli
sleep 1
for agent in claude cursor codex copilot; do
    if want "$agent"; then
        uipro init --ai "$agent" --global
        sleep 1
    fi
done
if want cline; then
    # universal installs to ~/.agents/skills, which Cline reads (uipro has no cline target)
    uipro init --ai universal --global
    sleep 1
fi
start_echo "UI/UX Pro Installed"

###########################################################################

start_echo "Installing Archify"
for agent in $AGENTS; do
    skills_agent=$agent
    [ "$agent" = claude ] && skills_agent=claude-code
    [ "$agent" = copilot ] && skills_agent=github-copilot
    npx -y skills add tt-a1i/archify --skill archify --agent "$skills_agent" --global --copy --yes
    sleep 1
done
start_echo "Archify Installed"

###########################################################################

start_echo "Installing RTK"
brew install rtk
sleep 1
for agent in $AGENTS; do
    if [ "$agent" = codex ]; then
        rtk init -g --codex
    elif [ "$agent" = copilot ]; then
        rtk init -g --copilot
    elif [ "$agent" = cline ]; then
        rtk init --agent cline --auto-patch
        mkdir -p "$HOME/.cline/rules"
        mv "$PWD/.clinerules" "$HOME/.cline/rules/rtk.md"
    else
        rtk init -g --agent "$agent" --auto-patch
    fi
    sleep 1
done

start_echo "RTK Installed Successfully"

###########################################################################

start_echo "Installing Codebase Memory"

if ! command -v codebase-memory-mcp >/dev/null 2>&1; then
    start_echo "Installing the Codebase Intelligence"
    # --skip-config: agent setup happens below, for the selected agents only
    curl -fsSL https://raw.githubusercontent.com/DeusData/codebase-memory-mcp/main/install.sh | bash -s -- --skip-config
    start_echo "Codebase Intelligence Successfull"
fi
clients="${AGENTS// /,}"
codebase-memory-mcp install -y --clients="${clients//copilot/copilot-cli}"
codebase-memory-mcp config set auto_index true
codebase-memory-mcp config set auto_watch true

start_echo "Indexing the Projects"

bash "$(dirname "$0")/index_projects.sh"

start_echo "Project Indexing Successfull"

###########################################################################
