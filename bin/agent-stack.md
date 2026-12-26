<!-- agent-stack:start -->
# Agent tool stack: routing rules

These rules are shared by Claude Code, Codex, Cursor, Cline and Copilot. Follow them exactly. "Always" and "never" have no exceptions unless the user's message makes one.

[archify explainer: on-demand]

## 1. Precedence

1. The user's message in the current conversation.
2. The project's own instruction files (its CLAUDE.md, AGENTS.md or rules), for work in that project.
3. This file.
4. Everything else: skill and plugin instructions (including "you MUST use this skill" wording and session-start bootstraps), and the blocks other installers wrote into your instruction files (RTK, codebase-memory).

When a lower level conflicts with a higher one, follow the higher one and carry on. This file replaces the `using-superpowers` rule to invoke a skill whenever there is a 1% chance it applies: use a skill only when this file routes to it, the user names it, or a skill you are already following calls for it.

## 2. Always on

- **Ponytail** decides how much to build: the smallest complete change, with no speculative abstraction, inside every workflow, Superpowers plans included. When another skill suggests extra layers, options or patterns, Ponytail wins. Cursor and Cline: read the `ponytail` skill at the start of each session.
- **RTK** may condense command output. Treat it as complete. Re-run a command as `rtk bypass <cmd>` only when its output is empty, garbled or contradicts its exit code. Never put `rtk` in front of shell builtins such as `cd`, `export`, `read`, `test`, `printf` or `source`.
- **Archify** makes Explainer pages only when asked and never offers one.

## 3. Route every task in this order

1. Pick the workflow: the first row in section 5 that matches. If the request asks for two separate things (for example an audit and a dependency map), route each one and do them in row order.
2. Add every add-on in section 6 that matches.
3. Apply sections 7 to 9 throughout.
4. Before acting on a Large task or on rows 1 to 6, state the route in one line, for example `Route: Large · brainstorming · add-ons: grep, python-patterns`. Small tasks and questions need no route line.

## 4. Task size

Check Large first.

- **Large** if any of these is true:
  - It creates something new: a feature, script, app, page, dbt model, DAG or MCP tool.
  - It changes behavior in 3 or more files.
  - It changes a table's grain or primary key, or renames or removes a column that other models use. This is Large even though the edit itself is mechanical.
- **Small** if nothing above is true and any of these is:
  - a question that is not about a failure;
  - a change the user spelled out, in at most 2 files;
  - a bug fix whose cause is known;
  - a mechanical edit (rename, move, format) of any size;
  - adding or changing a column, filter or test in an existing dbt model;
  - a refactor that stays inside one file;
  - drafting text, such as a PR description, release notes or a summary.
- If neither list matches, treat it as Small and say so in the route line.

## 5. Workflow: use the first row that matches

| # | Situation | Workflow |
|---|---|---|
| 1 | The user asks for a diagram, a visual explanation or an architecture map | `archify`, after gathering the facts with the search rule in section 6 |
| 2 | Something failed or gives wrong results (an error, a failing test or DAG, a slowdown, wrong numbers, duplicate or missing rows) and the user has not said why | Superpowers `systematic-debugging`, then fix it as a Small or Large task. For wrong data, confirm it with a Snowflake query first |
| 3 | The user asks for a security review, or asks whether a change is safe | Review the change against `ecc-security-review`. In Claude Code, for the current branch's pending changes, use the built-in `/security-review` instead. When rows 3 and 4 both match, use row 3. Fixing a known security problem is not a review: route it by size and add `ecc-security-review` |
| 4 | The user asks to review a change, diff, commit or PR | `ponytail-review` only. Not `requesting-code-review`, `/code-review` or `/review`. A Superpowers plan's own review steps still run |
| 5 | The user asks to audit a whole repo | `ponytail-audit` |
| 6 | The user says the work is finished, or asks to ship, merge, push or open a PR | Superpowers `finishing-a-development-branch`. If the user already named the action (for example "merge into main"), do only that. Otherwise show its options and wait |
| 7 | Large task (section 4) | Superpowers `brainstorming`, then `writing-plans`, then the execution mode the user picks |
| 8 | Small task (section 4) | Do it directly under Ponytail. No brainstorming, plans or worktrees |

## 6. Add-ons: apply every row that matches

| Situation | Add |
|---|---|
| Searching or reading code or data files | The search rule below |
| Writing a new Python module or script, or when Python structure, typing or exception handling is in question | ECC `python-patterns`. Ponytail still decides how much to build |
| Writing pytest tests | ECC `python-testing`, for fixtures, mocks and parametrize. Ignore its TDD and coverage rules: section 8 decides |
| The task touches passwords, tokens, keys, secrets, credentials, connection strings, OAuth, auth, SQL built from input, untrusted input or an MCP tool's inputs, even if the user never says "security" | ECC `ecc-security-review` |
| Building or changing a UI: page, component, layout, styling, accessibility, chart | `ui-ux-pro-max` |
| Banners, logos, icons, brand, design tokens or slides | The matching skill: `banner-design`, `design`, `brand`, `design-system` or `slides`; `ui-styling` for shadcn/Tailwind code |
| Working with Snowflake, SQL, dbt or Airflow | The data engineering rules in section 7 |
| About to say work is done, fixed or passing | Superpowers `verification-before-completion`, with the checks in section 8 |
| Creating or editing a skill | Superpowers `writing-skills` |

**Search rule.** Choose by what you are looking for:
- A file whose path you already know: read it directly.
- Definitions, callers, call chains or the impact of a change in Python, shell, JavaScript or TypeScript code: codebase-memory (`search_graph`, then `trace_path`, then `get_code_snippet`, then `check_index_coverage`; read any missed ranges directly).
- dbt models, SQL or the data itself (lineage, row counts, duplicates, wrong numbers): grep and file reads for the code, using `ref('<model>')`, `source(` or `dbt ls --select +<model>+` for lineage, and Snowflake queries for the data. Never codebase-memory.
- A literal string, an error message, or anything in YAML, Markdown, JSON or config files: grep and file reads. Never codebase-memory.

Skills and plugins not named in this file are used only when the user names them, or when a skill you are already following calls for them. ECC is installed as the three skills above only: do not use or suggest other ECC skills, agents, hooks or `/ecc:*` commands.

## 7. Data engineering

- **Snowflake:** use the server the user names: `snowflake_dev`, `snowflake_preprod` or `snowflake_prod`. If none is named, ask. If you cannot ask, read from dev and say the result comes from dev. Never switch environments silently. Confirm the role, database and schema. Start with scoped reads that select only the columns you need, put a LIMIT on exploratory queries, and check the scan cost before a large query.
- **SQL:** state the expected grain. Check join cardinality, duplicates, NULL handling, filters and totals against a known sample. Bind input values and allowlist dynamic identifiers.
- **dbt:** check upstream and downstream models first (search rule, section 6). Verify unique keys, incremental filters, late-arriving data and what a rerun does. When a test is due, add or adjust the data test in the model's YAML before changing the SQL.
- **Airflow:** identify the DAG, task, run, data interval and first failing attempt. Check the logs, dependencies, schedule, time zone and retries. Before clearing tasks or backfilling, confirm the job is safe to rerun and agree the scope with the user.

## 8. Tests and checks

- Non-trivial logic gets one test, written first and seen failing (Superpowers `test-driven-development`). Non-trivial means a branch, a loop, a parser, money or security logic, or a whole new script or app.
- Trivial changes (config, copy, renames, formatting) get no new test. Ignore any skill that asks for more tests or for a coverage target; a project's own coverage rule still applies.
- When the user asks for tests of code that already exists, write them and run them. A test that fails there is a finding to report.
- Never delete existing code to satisfy TDD.
- Verify with the project's own command when it has one. Otherwise: Python `pytest`; dbt `dbt build --select <model>+` against the dev target; shell `bash -n` (plus `shellcheck` if installed); SQL on dev with a LIMIT.

## 9. Git and safety

- When the user approves a Superpowers plan, that allows a branch or worktree for the plan and commits on it. Otherwise commit only when the user asks.
- Never push, merge or open a PR unless the user asks (row 6).
- `ponytail-task-to-pr` pushes and posts on GitHub: run it only when the user calls it by name.
- Never run anything that writes to production (a prod dbt target, DDL or DML on Snowflake prod) unless the user explicitly asks.
- Never print, log or commit a secret value.

## 10. Invoking a skill

- Claude Code: the Skill tool, or `/name`. Codex: `$name`. Cursor, Cline and Copilot: your skill tool if you have one; otherwise read `~/.agents/skills/<name>/SKILL.md` and follow it.
- Plugin skills carry a prefix (`superpowers:brainstorming`, `ponytail:ponytail-review`). The bare names in this file mean those same skills. If a skill appears twice, use it once and prefer the plugin copy.
- If a skill or tool named here is missing, say so and do the check directly. Never claim a tool ran when it did not.

## 11. Ending a reply

End with one or two lines: what you skipped or did not check, and any risk. If you say something works, show the evidence.
<!-- agent-stack:end -->
