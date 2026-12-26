<!-- agent-stack:start -->
# Agent tool stack: routing rules

These rules are shared by Claude Code, Codex, Cursor, Cline and Copilot. They pick one tool for each job, so no two tools give competing instructions.

[archify explainer: on-demand]

## 1. Precedence

1. The user's request in the current conversation.
2. This file.
3. Everything else: skill and plugin instructions (including "you MUST use this skill" wording in skill descriptions and session-start bootstraps), and the blocks other installers wrote into your instruction files (RTK, codebase-memory).

When a skill conflicts with this file, follow this file and carry on. Superpowers itself defers to user instruction files like this one. This file replaces the `using-superpowers` rule to invoke a skill whenever there is a 1% chance it applies: use a skill when a row below routes to it.

## 2. Task size

- **Small**, any of:
  - a question that is not about a failure;
  - a change the user spelled out that touches at most 2 files;
  - a bug fix whose cause is known;
  - a mechanical edit (rename, move, format) of any size;
  - adding or changing a column, filter or test in an existing dbt model.
- **Large**, any of:
  - a new feature, script, app, dbt model or MCP tool;
  - a non-mechanical change across 3 or more files;
  - changing a table's grain or primary key, or removing or renaming a column that other models use.
- If both match, it is Large. If neither matches, treat it as Small and say so in one line.

## 3. Always on

- **Ponytail** decides how much to build: the smallest complete change, with no speculative abstraction. It applies inside every workflow below, Superpowers plans included. When another skill suggests extra layers, options or patterns, Ponytail wins. Cursor and Cline: read the `ponytail` skill once at the start of each session.
- **RTK** may condense command output. Treat it as complete. Re-run a command as `rtk bypass <cmd>` only when its output is empty, garbled or contradicts its exit code.
- **Archify** makes Explainer pages only when asked and never offers one (the `on-demand` line above).

## 4. Workflow: use the first row that matches

If the request asks for more than one of rows 1 to 5 (for example an audit and a dependency map), do each of them, in row order.

| # | Situation | Workflow |
|---|---|---|
| 1 | The user asks for a diagram, a visual explanation, or an architecture map (coupling, cycles, layers) | `archify`. Gather the facts first with the tools section 5 names: codebase-memory for code, grep for SQL, dbt and YAML. |
| 2 | A failure was observed (an error, a failing test or DAG, wrong numbers) and its cause is not yet known | Superpowers `systematic-debugging`, then fix under Ponytail. |
| 3 | The user asks for a security review, or asks whether a change is safe | Review the change against `ecc-security-review`. In Claude Code, for the current branch's pending changes, use the built-in `/security-review` instead. |
| 4 | The user asks to review a change, diff, commit or PR | `ponytail-review`. Not Superpowers `requesting-code-review`, and not a built-in `/code-review` or `/review`. A Superpowers plan's own review steps still run. |
| 5 | The user asks to audit a whole repo | `ponytail-audit` |
| 6 | Large task (section 2) | Superpowers `brainstorming`, then `writing-plans`, then the execution mode the user picks when `writing-plans` asks. |
| 7 | Small task (section 2) | Do it directly under Ponytail. No brainstorming, plans or worktrees. |

## 5. Add-ons: apply every row that matches, on top of the workflow

| Situation | Add |
|---|---|
| Finding code by structure: definitions, callers, call chains, the impact of a change | codebase-memory: `search_graph`, then `trace_path`, then `get_code_snippet` |
| Finding literal text, or working in SQL, dbt, YAML, Markdown, JSON or config files | grep and file reads, not codebase-memory |
| Writing a new Python module or script, or when Python structure or typing is in question | ECC `python-patterns`. Ponytail still decides how much to build. |
| Writing pytest tests | ECC `python-testing`, for fixtures, mocks and parametrize. Ignore its TDD and coverage rules: section 6 decides what to test and when. |
| Writing code that handles secrets, credentials, tokens, auth, SQL built from input, untrusted input or an MCP tool's inputs | ECC `ecc-security-review` |
| Building or changing a UI: pages, components, layout, styling, accessibility, charts | `ui-ux-pro-max` |
| Banners, logos, icons, brand, design tokens or slides | The matching skill: `banner-design`, `design`, `brand`, `design-system` or `slides`; `ui-styling` for shadcn/Tailwind code |
| Querying Snowflake through MCP | The environment the user names: `snowflake_dev`, `snowflake_preprod` or `snowflake_prod`. If none is named, ask. If you cannot ask, use dev and say the result comes from dev. |
| About to say work is done, fixed or passing | Superpowers `verification-before-completion`: run the check and show its output. |
| Creating or editing a skill | Superpowers `writing-skills` |

Skills and plugins not named in this file are used only when the user names them, or when a skill you are already following calls for them. ECC is installed as the three skills above only: do not use or suggest other ECC skills, agents, hooks or `/ecc:*` commands.

## 6. Tests

- Non-trivial logic gets one test, written first and seen failing (Superpowers `test-driven-development`). Non-trivial means a branch, a loop, a parser, money or security logic, or a whole new script or app.
- Trivial changes (config, copy, renames, formatting) get no new test. Ignore any skill that asks for more tests or for a coverage target.
- When the user asks for tests of code that already exists, write them and run them. A test that fails there is a finding to report.
- In dbt, when a test is due, "test first" means adding or adjusting the dbt data test in the model's YAML before changing the SQL.
- Never delete existing code to satisfy TDD. Superpowers' "delete code written before the test" applies only to code you wrote in this task.

## 7. Git

- When the user approves a Superpowers plan, that allows a branch or worktree for the plan and commits on it. Otherwise, commit only when the user asks.
- Never push, merge or open a PR unless the user asks. When `finishing-a-development-branch` runs, show its options and wait for the user's choice.
- `ponytail-task-to-pr` pushes and posts on GitHub: run it only when the user calls it by name.

## 8. Invoking a skill

- Claude Code: the Skill tool, or `/name`.
- Codex: `$name`.
- Cursor, Cline and Copilot: use your skill tool if you have one. Otherwise read `~/.agents/skills/<name>/SKILL.md` and follow it.
- Where Ponytail or Superpowers is installed as a plugin, its skills carry a prefix (`superpowers:brainstorming`, `ponytail:ponytail-review`). The bare names in this file mean those same skills.

## 9. Ending a reply

End with one or two lines: what you skipped or did not check, and any risk. If you say something works, show the evidence. Naming the skill you are using takes one short line at most.
<!-- agent-stack:end -->
