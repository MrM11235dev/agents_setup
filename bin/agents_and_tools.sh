#!/bin/bash

set -euo pipefail

ssd_path="/Volumes/manoj_ssd"
project_dir="$ssd_path/Projects"
mcp_path="$project_dir/Manoj/mcp_tools"
bin_dir="$(dirname "$0")"
rules="$bin_dir/agent-stack.md"
start='<!-- agent-stack:start -->'
end='<!-- agent-stack:end -->'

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

# Validate before running installers. A misplaced end marker could otherwise
# cause an in-place edit to delete everything after the start marker.
check_rules() {
    local file="$1" markers
    if [ -L "$file" ] || { [ -e "$file" ] && [ ! -f "$file" ]; }; then
        echo "Expected a regular file: $file" >&2
        exit 1
    fi
    [ -f "$file" ] || return 0
    markers=$(awk '/<!-- agent-stack:(start|end) -->/' "$file")
    if [ -z "$markers" ] && [ "${2:-}" != required ]; then return 0; fi
    if [ "$markers" != "$start"$'\n'"$end" ]; then
        echo "Invalid agent-stack markers in $file" >&2
        exit 1
    fi
}

start_echo "Checking prerequisites for $AGENTS"
commands=(brew curl git node npm npx shasum)
targets=()
set -f # Never expand globs in the space-separated agent list.
for agent in $AGENTS; do
    case $agent in
        claude)  commands+=(claude); targets+=("$HOME/.claude/CLAUDE.md") ;;
        codex)   commands+=(codex); targets+=("$HOME/.codex/AGENTS.md") ;;
        cursor)  commands+=(cursor-agent jq); targets+=("$HOME/.cursor/AGENT_STACK.md") ;;
        cline)   targets+=("$HOME/.cline/rules/agent-stack.md") ;;
        copilot) commands+=(copilot); targets+=("$HOME/.copilot/copilot-instructions.md") ;;
        *) echo "Unknown agent: $agent" >&2; exit 1 ;;
    esac
done
[ "${#targets[@]}" -gt 0 ] || { echo "No agents selected" >&2; exit 1; }
for cli in "${commands[@]}"; do
    command -v "$cli" >/dev/null || { echo "Missing $cli" >&2; exit 1; }
done
for file in "$rules" "$bin_dir/index_projects.sh" "$mcp_path"/{snowflake,google_workspace,mcp_stack}/install.sh; do
    [ -f "$file" ] && [ -r "$file" ] || { echo "Missing or unreadable: $file" >&2; exit 1; }
done
check_rules "$rules" required
for file in "${targets[@]}"; do check_rules "$file"; done
hooks="$HOME/.cursor/hooks.json"
if want cursor && [ -L "$hooks" ]; then
    echo "Refusing to replace a linked Cursor configuration: $hooks" >&2
    exit 1
fi
if want cursor && [ -f "$hooks" ]; then
    jq -e 'type == "object" and ((.hooks.sessionStart // []) | type == "array")' "$hooks" >/dev/null
fi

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
# Stage each change beside its target so a failed write leaves the original intact.
tmp=""
trap 'if [ -n "$tmp" ]; then rm -f "$tmp"; fi' EXIT
stage_file() {
    mkdir -p "$(dirname "$1")"
    tmp=$(mktemp "$1.tmp.XXXXXX")
    if [ -f "$1" ]; then cp -p "$1" "$tmp"; fi
}

# The first Cursor/Cline install used a standalone, unmarked copy of the guide.
# Only replace that exact version wholesale. Keep any other unmanaged content.
legacy_hash=70c2d4e89eaa81cd7bee3397c4200f5cb8ed0ef77c2d0a405c9b7c9efb89f3c3
for file in "${targets[@]}"; do
    check_rules "$file" # RTK and codebase-memory may have edited it since preflight.
    stage_file "$file"
    if grep -qxF "$start" "$tmp"; then
        sed -e "/^$start\$/r $rules" -e "/^$start\$/,/^$end\$/d" "$file" > "$tmp"
    else
        case "$file" in
            */.cursor/AGENT_STACK.md|*/.cline/rules/agent-stack.md)
                if [[ $(shasum -a 256 "$tmp") == "$legacy_hash "* ]]; then : > "$tmp"; fi ;;
        esac
        if [ -n "$(tail -c1 "$tmp")" ]; then echo >> "$tmp"; fi
        cat "$rules" >> "$tmp"
    fi
    check_rules "$tmp" required
    mv "$tmp" "$file"
done

if want cursor; then
    # Use an absolute jq path because the IDE may have a different PATH.
    printf -v cmd '%q -Rs %q %q' "$(command -v jq)" '{additional_context: .}' "$HOME/.cursor/AGENT_STACK.md"
    stage_file "$hooks"
    if [ -f "$hooks" ]; then cat "$hooks"; else echo '{"version":1}'; fi |
        jq -e --arg cmd "$cmd" '
            .hooks.sessionStart = [(.hooks.sessionStart // [])[] |
                select(.command // "" | (contains("/.cursor/AGENT_STACK.md") and contains("additional_context")) | not)
            ] + [{command:$cmd}]
        ' > "$tmp"
    mv "$tmp" "$hooks"
fi
start_echo "Shared agent instructions installed. Restart the selected agents"
