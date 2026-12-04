#!/bin/bash

set -euo pipefail

base_url="https://raw.githubusercontent.com/MrM11235dev/agents_setup/main/bin"

my_setup() {
    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "$tmp_dir"' EXIT

    # index_projects.sh is not run here; agents_and_tools.sh calls it from the same dir.
    for script in setup_podman.sh agents_and_tools.sh index_projects.sh; do
        curl -fsSL "$base_url/$script" -o "$tmp_dir/$script"
    done

    for script in setup_podman.sh agents_and_tools.sh; do
        echo ""
        echo "###@@@ Running $script...!!!"
        echo ""
        bash "$tmp_dir/$script"
    done
}

my_setup "$@"
