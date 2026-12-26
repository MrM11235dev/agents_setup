#!/bin/bash
# Run the installer offline with a temporary home, SSD and external commands.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'echo "Failed at line $LINENO" >&2' ERR
host_jq=$(command -v jq)
export fixture="$tmp/checkout" PATH="$tmp/tools:/usr/bin:/bin"
mkdir -p "$fixture/bin" "$tmp/tools" "$tmp/empty"
ln -s "$host_jq" "$tmp/tools/jq"
cp install.sh "$fixture/"
cp bin/agent-stack.md "$fixture/bin/"
sed 's|^ssd_path=.*|ssd_path="$fixture"|' bin/agents_and_tools.sh > "$fixture/bin/agents_and_tools.sh"
grep -qxF 'ssd_path="$fixture"' "$fixture/bin/agents_and_tools.sh"
touch "$fixture/bin/index_projects.sh"
for mcp in snowflake google_workspace mcp_stack; do
    mkdir -p "$fixture/Projects/Manoj/mcp_tools/$mcp"
    touch "$fixture/Projects/Manoj/mcp_tools/$mcp/install.sh"
done
for cmd in codex cursor-agent copilot brew npm node git uipro sleep codebase-memory-mcp; do
    ln -s /usr/bin/true "$tmp/tools/$cmd"
done
cat > "$tmp/tools/npx" <<'STUB'
#!/bin/bash
echo "$*" >> "$HOME/calls"
STUB
cat > "$tmp/tools/rtk" <<'STUB'
#!/bin/bash
if [[ "$*" == *cline* ]]; then echo rtk > .clinerules; fi
STUB
cat > "$tmp/tools/curl" <<'STUB'
#!/bin/bash
: "${ALLOW_DOWNLOAD:?Local install attempted a download}"
cp "$fixture/bin/${2##*/}" "$4"
STUB
chmod +x "$tmp/tools/"{npx,rtk,curl}
ln -s npx "$tmp/tools/claude"
cd "$tmp/empty"

export HOME="$tmp/incomplete" AGENTS=codex
mkdir "$HOME"
mv "$fixture/bin/agents_and_tools.sh" "$fixture/saved"
if bash "$fixture/install.sh" >"$tmp/error" 2>&1; then exit 1; fi
grep -q 'agents_and_tools.sh' "$tmp/error"
mv "$fixture/saved" "$fixture/bin/agents_and_tools.sh"
echo 'PASS incomplete checkout rejected locally'

agents=(claude codex cursor cline copilot)
files=(.claude/CLAUDE.md .codex/AGENTS.md .cursor/AGENT_STACK.md .cline/rules/agent-stack.md .copilot/copilot-instructions.md)
for mask in {1..31}; do
    export HOME="$tmp/home $mask" AGENTS=""
    mkdir "$HOME"
    for i in {0..4}; do
        if ((mask & (1 << i))); then AGENTS+="${AGENTS:+ }${agents[i]}"; fi
    done
    bash "$fixture/install.sh" >/dev/null
    for i in {0..4}; do
        f="$HOME/${files[i]}"
        if ((mask & (1 << i))); then cmp "$fixture/bin/agent-stack.md" "$f"; else test ! -e "$f"; fi
    done
    test "$(grep -c 'superpowers@claude-plugins-official' "$HOME/calls")" = "$((mask & 1))"
    test "$(grep -c 'add obra/superpowers ' "$HOME/calls")" = "$((mask > 1))"
    test "$(grep -c 'add affaan-m/ECC ' "$HOME/calls")" = 2
    grep -q -- '--skill python-patterns python-testing --agent' "$HOME/calls"
    grep -q -- '--skill security-review --rename ecc-security-review --agent' "$HOME/calls"
done
echo 'PASS all 31 local selections and ECC skill names'

for f in "${files[@]}"; do
    printf 'before\n<!-- agent-stack:start -->\nold\n<!-- agent-stack:end -->\nafter\n' > "$HOME/$f"
done
hooks="$HOME/.cursor/hooks.json"
echo '{"version":1,"hooks":{"preToolUse":[{"command":"keep"}],"sessionStart":[{"command":"cat ~/.cursor/AGENT_STACK.md > log"}]}}' > "$hooks"
echo 'project rule' > .clinerules
ALLOW_DOWNLOAD=yes bash < "$fixture/install.sh" >/dev/null
bash "$fixture/install.sh" >/dev/null
grep -qx 'project rule' .clinerules
{ echo before; cat "$fixture/bin/agent-stack.md"; echo after; } > "$tmp/expected"
for f in "${files[@]}"; do cmp "$tmp/expected" "$HOME/$f"; done
jq -e '.hooks.preToolUse[0].command=="keep" and (.hooks.sessionStart[0].command|startswith("cat ")) and (.hooks.sessionStart|length)==2' "$hooks" >/dev/null
bash -c "$(jq -r '.hooks.sessionStart[1].command' "$hooks")" | jq -jr .additional_context | cmp "$tmp/expected" -
echo 'PASS piped installation, repeat runs, custom instructions and Cursor hook'

export AGENTS=codex
target="$HOME/.codex/AGENTS.md"
cp "$fixture/bin/agent-stack.md" "$tmp/guide"
echo ': > "$fixture/bin/agent-stack.md"' > "$fixture/bin/index_projects.sh"
if bash "$fixture/install.sh" >"$tmp/error" 2>&1; then exit 1; fi
cmp "$target" "$tmp/expected"
cp "$tmp/guide" "$fixture/bin/agent-stack.md"
: > "$fixture/bin/index_projects.sh"
echo 'PASS a template emptied during installation leaves the old file intact'

start='<!-- agent-stack:start -->'
end='<!-- agent-stack:end -->'
for markers in "$start" "$end" "$end\n$start" "$start\n$end\n$start\n$end"; do
    printf '%b\nkeep me\n' "$markers" > "$target"
    cp "$target" "$tmp/original"
    if bash "$fixture/install.sh" >"$tmp/error" 2>&1; then echo "Accepted $markers"; exit 1; fi
    cmp "$target" "$tmp/original"
done
echo 'PASS malformed instruction blocks rejected without data loss'

rm "$target" "$HOME/calls" "$tmp/tools/codex"
if bash "$fixture/install.sh" >"$tmp/error" 2>&1; then exit 1; fi
grep -qi 'missing.*codex' "$tmp/error"
test ! -e "$HOME/calls"
test ! -e "$target"
echo 'PASS missing dependency stops installation'
