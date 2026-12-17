#!/bin/bash

set -euo pipefail

base_url="https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/bin"

# Arrow-key multi-select that sets AGENTS. Keys come from /dev/tty because stdin is the curl pipe.
select_agents() {
    local agents=(claude codex cursor cline)
    local labels=("Claude Code" "Codex" "Cursor" "Cline")
    local checked=(0 0 0 0)
    local n=${#agents[@]}
    local cur=0 drawn=0 key rest i ptr label # cur: agent row, n = Accept, n+1 = Exit

    while true; do
        {
            [ "$drawn" -eq 1 ] && printf '\033[%dA' $((n + 4))
            drawn=1
            printf '\033[KSelect the agents to install the tools and plugins for:\n'
            printf '\033[K(Up/Down to move, Left/Right for Accept/Exit, Space to toggle or choose, Enter to accept)\n'
            for ((i = 0; i < n; i++)); do
                ptr=" "; [ "$i" -eq "$cur" ] && ptr=">"
                label="[ ]"; [ "${checked[i]}" -eq 1 ] && label="[x]"
                printf '\033[K  %s %s %s\n' "$ptr" "$label" "${labels[i]}"
            done
            ptr=" "; label=" "
            [ "$cur" -eq "$n" ] && ptr=">"
            [ "$cur" -eq $((n + 1)) ] && label=">"
            printf '\033[K\n\033[K  %s Accept    %s Exit\n' "$ptr" "$label"
        } >/dev/tty

        IFS= read -rsn1 key </dev/tty
        if [ "$key" = $'\e' ]; then read -rsn2 rest </dev/tty; key+=$rest; fi
        [ -z "$key" ] && cur=$n # Enter accepts from any row
        case $key in
            $'\e[A' | k) if [ "$cur" -ge "$n" ]; then cur=$((n - 1)); elif [ "$cur" -eq 0 ]; then cur=$n; else cur=$((cur - 1)); fi ;;
            $'\e[B' | j) if [ "$cur" -ge "$n" ]; then cur=0; else cur=$((cur + 1)); fi ;;
            $'\e[C' | $'\e[D' | h | l) [ "$cur" -ge "$n" ] && cur=$((2 * n + 1 - cur)) ;; # swap Accept <-> Exit
            ' ' | '') # Space or Enter
                if [ "$cur" -lt "$n" ]; then
                    checked[cur]=$((1 - checked[cur]))
                elif [ "$cur" -eq "$n" ]; then
                    AGENTS=""
                    for ((i = 0; i < n; i++)); do
                        [ "${checked[i]}" -eq 1 ] && AGENTS+="${AGENTS:+ }${agents[i]}"
                    done
                    [ -n "$AGENTS" ] && return 0
                    echo "No agent is selected. Select at least one agent for installation to continue." >/dev/tty
                    exit 1
                else
                    echo "Exiting without installing anything." >/dev/tty
                    exit 0
                fi
                ;;
        esac
    done
}

my_setup() {
    # Preset AGENTS (e.g. AGENTS="claude cline") skips the menu for non-interactive runs.
    [ -n "${AGENTS:-}" ] || select_agents
    export AGENTS
    echo "Installing for: $AGENTS"

    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "$tmp_dir"' EXIT

    # index_projects.sh is not run here; agents_and_tools.sh calls it from the same dir.
    for script in agents_and_tools.sh index_projects.sh; do
        curl -fsSL "$base_url/$script" -o "$tmp_dir/$script"
    done

    for script in agents_and_tools.sh; do
        echo ""
        echo "###@@@ Running $script...!!!"
        echo ""
        bash "$tmp_dir/$script"
    done
}

my_setup "$@"
