#!/bin/bash

set -euo pipefail

ssd_path="/Volumes/manoj_ssd"
project_dir="$ssd_path/Projects"
mcp_path="$project_dir/Manoj/mcp_tools"
bin_dir="$(dirname "$0")"
rules="$bin_dir/agent-stack.md"

### Creating a standard echo function with new line at the start and the end of the echo string
start_echo() {
    echo ""
    echo "###@@@ $1...!!!"
    echo ""
}

###########################################################################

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

###########################################################################

# Pass AGENTS as args so the installers skip their own agent menu.
start_echo "Setting up MCPs to all the tools"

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
        mkdir -p "$HOME/.cline/rules"
        # RTK generates .clinerules in the current directory. Leave the project alone.
        (
            work=$(mktemp -d)
            trap 'rm -rf "$work"' EXIT
            cd "$work"
            rtk init --agent cline --auto-patch
            mv .clinerules "$HOME/.cline/rules/rtk.md"
        )
    else
        rtk init -g --agent "$agent" --auto-patch
    fi
    sleep 1
done

start_echo "RTK Installed Successfully"

###########################################################################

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

bash "$bin_dir/index_projects.sh"
###########################################################################

start_echo "Installing Superpowers"
if want claude; then
    claude plugin install --scope user superpowers@claude-plugins-official
    sleep 1
fi
# The skills CLI puts Codex, Cursor, Cline and Copilot skills in one shared ~/.agents/skills,
# so one copy serves all four; a Codex or Copilot plugin on top would list every skill twice.
skills_agents=""
for agent in codex cursor cline copilot; do
    if want "$agent"; then
        skills_agents+=" ${agent/copilot/github-copilot}"
    fi
done
if [ -n "$skills_agents" ]; then
    npx -y skills add obra/superpowers --skill '*' --agent $skills_agents --global --copy --yes # unquoted: one arg per agent
    sleep 1
fi
start_echo "Superpowers Installed"

###########################################################################

start_echo "Installing ECC"
# Three skills only: the full ECC plugin (300+ skills, agents, hooks) duplicates Superpowers, Ponytail and the rest.
skills_agents="${AGENTS/claude/claude-code}"
skills_agents="${skills_agents/copilot/github-copilot}"
npx -y skills add affaan-m/ECC --skill python-patterns python-testing --agent $skills_agents --global --copy --yes
sleep 1
# Renamed: a personal skill called security-review would replace Claude Code's built-in /security-review.
npx -y skills add affaan-m/ECC --skill security-review --rename ecc-security-review --agent $skills_agents --global --copy --yes
sleep 1
start_echo "ECC Installed"

###########################################################################

start_echo "Installing the shared agent instructions"
# Last on purpose, so the guide sits below what RTK and codebase-memory wrote.
for agent in $AGENTS; do
    case $agent in
        claude)  file="$HOME/.claude/CLAUDE.md" ;;
        codex)   file="$HOME/.codex/AGENTS.md" ;;
        cursor)  file="$HOME/.cursor/AGENT_STACK.md" ;;
        cline)   file="$HOME/.cline/rules/agent-stack.md" ;;
        copilot) file="$HOME/.copilot/copilot-instructions.md" ;;
        *) continue ;;
    esac
    mkdir -p "$(dirname "$file")"
    touch "$file"
    # Drop the copy from the last run. Only when the end marker exists, otherwise sed would delete to the end of the file.
    if grep -qx '<!-- agent-stack:end -->' "$file"; then
        sed -i '' '/^<!-- agent-stack:start -->$/,/^<!-- agent-stack:end -->$/d' "$file"
    fi
    if [ -n "$(tail -c1 "$file")" ]; then echo >> "$file"; fi
    cat "$rules" >> "$file"
done
start_echo "Shared agent instructions installed. Restart the selected agents"
