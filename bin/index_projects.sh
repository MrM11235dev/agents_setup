#!/bin/bash

set -euo pipefail

ssd_path="/Volumes/manoj_ssd"
project_dir="$ssd_path/Projects"

### Terminal colours (exported so the xargs child shells can use them)
green=$'\033[0;32m'
red=$'\033[0;31m'
reset=$'\033[0m'
export green red reset

### Creating a standard echo function with new line at the start and the end of the echo string
success_echo() {
    echo ""
    echo "${green}###@@@ $1...!!!${reset}"
    echo ""
}

failed_echo() {
    echo ""
    echo "${red}###@@@ $1...!!!${reset}"
    echo ""
}

export -f success_echo
export -f failed_echo

export PATH="$HOME/.local/bin:$PATH"

if ! command -v codebase-memory-mcp >/dev/null 2>&1; then
    failed_echo "ERROR: codebase-memory-mcp not found"
    exit 1
fi

index_project() {
    PROJECT="$1"
    codebase-memory-mcp cli index_repository --repo-path "${PROJECT%/.git}" --mode full
    success_echo "Indexed ${PROJECT%/.git}"
}
export -f index_project

PARALLEL_JOBS=4

find "$project_dir" -type d -name ".git" -prune -print0 |
    xargs -0 -n 1 -P "$PARALLEL_JOBS" bash -c 'index_project "$1"' _