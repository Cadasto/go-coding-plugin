# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.11.1] - 2026-12-12

The symbol hint comes only where `gosym` answers: a `grep` filtering piped output, a standard package's call, `func Test` and a type's method listing no longer get one, and the main agent keeps its own three hints beside its subagents'.

### Fixed
- Hooks: `symbol-nudge.sh` stays silent for a `grep` behind a pipe, `rg` limited to another file type, a standard package's call (`fmt.Errorf`, `time.Now`, `t.Run`), `func Test` and a receiver with no method, each of which got a hint that misled or answered nothing.
- Hooks: `symbol-nudge.sh` counts the main agent apart from its subagents, gives one hint per name when searches run at once, and skips a payload over 32 KB whose request is not near its start instead of spending seconds on it.

## [0.11.0] - 2026-12-12

Symbol lookups get faster and harder to skip. `gosym` asks `gopls` about several definitions at once, adds `callers`, and is a bare command in Claude Code, subagents included; a new hook names the `gosym` call when a search asks a Go symbol question. One allow rule, `Bash(gosym *)`, now survives plugin updates. claude.ai and Cowork do not install a plugin with a `bin/` folder.

### Added
- Hooks: `symbol-nudge.sh` names the `gosym` call that answers a search asking a Go symbol question (Claude Code `PostToolUse` on `Grep`, and on `Bash` for `grep` or `rg`; Cursor `postToolUse` on `Grep|Shell`); one hint per name, three per agent in a session.
- Executables: `bin/gosym`, so `gosym` is a bare command on Claude Code's Bash `PATH`, in subagents too.
- Skills: `gosym` gains `callers`, the caller lines of the call hierarchy.
- Skills: `go-coding` *Symbol questions* opens with a question-to-call table, `go doc` and `grep` rows included.

### Changed
- Skills: `gosym` asks `gopls` about several definitions four at a time and names their count on stderr, with how to ask for one.
- Hooks: the session-start banner names `gosym` as a bare command under Claude Code, with `callers`; Cursor keeps the absolute path.
- Cursor rule `rules/go-context.mdc`: *Symbol questions* carries the same table and `callers`.
- Agents: `go-reviewer` calls `gosym` as a bare command, with `callers` for a function.
- Docs: `install.md` replaces the versioned-path allow rules with `Bash(gosym *)`; `testing.md`, `README.md` and `AGENTS.md` list the fourth hook and `bin/`.

## [0.10.0] - 2026-12-07

### Added
- Skills: `go-coding` gains a *Modules, dev tools and known vulnerabilities* section and routing row: `govulncheck ./...` on each dependency change, gating CI on its text run (`-format json|sarif|openvex` always exit 0), `go mod tidy -diff`, and `tool` directives for the dev tools a module runs.
- Cursor rule `rules/go-context.mdc`: carries the router's *Modules, dev tools and known vulnerabilities* section and row.
- Skills: `go-idioms` rows for `stringsbuilder`, `hostport`, `inline` (`//go:fix inline`), and the x/tools-only `slicesclip` and `reflecttypeassert`.
- Skills: `go-layout` pairs a `Deprecated:` forwarding function with `//go:fix inline`, so `go fix` migrates its callers.
- Skills: `go-errors` checks `sc.Err()`/`rows.Err()` after a `Scan`/`Next` loop, with a labelled Go 1.28 draft note on `go vet`'s `scannererr` and `sqlrowserr`; names gopls's `ptrtoerror` for a package returning both `E{}` and `&E{}`.
- Agents: `go-reviewer` reviews `go.mod` changes (local `replace`, an over-raised `go` line, a dependency the standard library covers, `tools.go`) and runs `govulncheck` on a dependency change.
- Docs: `install.md` lists `govulncheck`; `authoring.md` adds the `govulncheck` docs, Go tool dependencies and gopls release notes to the source registry.

### Changed
- Skills: `go-errors` wrap context names the action that failed, after Google Best Practices' *Adding information to errors*.
- Skills: `go-testing` takes `t.Context()` from the innermost `t`, and a `Cleanup` that needs a context uses `context.WithoutCancel` or `context.Background()`, after Google Style Decisions' *Contexts*.
- Skills: `go-idioms` `CutLast` row names gopls beside golangci-lint.
- Agents: `go-reviewer` body back under 10,000 characters.
- Docs: `authoring.md` records the 2026-12-04 re-read (Google style guide `4e404ae`, revive `4fecc5a`, Go 1.28 draft `a774b1d`, gopls v0.24.0, go1.27.4); `install.md` moves to gopls v0.24.x and go1.27.4.
- CI: `validate.yml` and `links.yml` pin Python 3.11, the scripts' floor, instead of `3.x`.
- Docs: `AGENTS.md` states the Python 3.11+ baseline for `scripts/*.py`.

### Fixed
- Scripts: `scripts/validate.py` and `scripts/usage-report.py` target Python 3.11+ and refuse an older interpreter in one line naming it (exit 2), instead of a `TypeError` on macOS's stock 3.9; `scripts/validate.sh` picks the first Python 3.11+ on `PATH` and soft-skips without one.

## [0.9.0] - 2026-10-31

Adds `gosym`, which answers a Go symbol question (definition, uses, implementations, callers) in one shell call, and routes the skills, the Cursor rule and `go-reviewer` through it.

### Added
- Skills: `go-coding` bundles `scripts/gosym`, which answers a symbol question (`def`, `refs`, `impl`, `calls`) from the symbol's name in one shell call.
- Scripts: `scripts/gosym-test.sh` tests `gosym` against a stub `gopls`; CI runs it.

### Changed
- Skills: `go-coding` *Symbol questions* and `go-layout` route shell lookups through `gosym`.
- Cursor rule `rules/go-context.mdc`: *Symbol questions* routes shell lookups through `gosym`.
- Agents: `go-reviewer` finds what a change affects with `gosym`.
- Hooks: the session-start banner names `gosym` by its absolute path, with its four questions.
- Docs: `install.md` gives a narrow and a broad allow rule for `gosym`, with what the broad one also approves.

### Fixed
- Skills, Cursor rule `rules/go-context.mdc`: the by-hand lookup queries `gopls workspace_symbol -matcher fuzzy '<Name>$'`, anchored at the name's end, instead of `-matcher casesensitive <Name>`.

## [0.8.1] - 2026-10-27

Fixes the Cursor hooks: the session-start line and the skill nudge now reach the model, on Cursor 3.9.8 or newer for the nudge.

### Added
- Scripts: `scripts/validate.py` requires `"version": 1` and no `${CLAUDE_PLUGIN_ROOT}` in `hooks/cursor-hooks.json`, a `matcher` on each Cursor `postToolUse` entry, and no `additional_context` script on Cursor `afterFileEdit`.
- Scripts: `scripts/validate.py --selftest` passes a case only on that check's own error, with a can-fail control.
- Scripts: `scripts/hooks-test.sh` covers the Cursor session-start JSON, both reported Cursor edit payloads, the once-per-conversation nudge and relative Cursor paths in both edit hooks.

### Fixed
- Hooks: under Cursor, `session-start.sh` inspects `CURSOR_PROJECT_DIR` (silent without it) and returns `additional_context` naming `/<skill>`.
- Hooks: `skill-nudge.sh` moves from Cursor `afterFileEdit` to `postToolUse` (matcher `Write|StrReplace`) and returns `additional_context` naming `/<skill>`.
- Hooks: under Cursor, `skill-nudge.sh` says "this file" for a `Write`, whose `content` can be the whole file.
- Hooks: `format-on-save.sh` and `skill-nudge.sh` join a relative Cursor path to `CURSOR_PROJECT_DIR`.
- Hooks: `skill-nudge.sh` prints nothing to stderr when its once-per-session marker cannot be written.
- Hooks: `hooks/cursor-hooks.json` carries `"version": 1` and per-hook timeouts.
- Docs: `docs/install.md` names Cursor 3.9.8 as the first build that passes `postToolUse` context to the model, and the edit payloads the Cursor wiring reads.

## [0.8.0] - 2026-10-27

Moves the standards baseline to **Go 1.27+** and routes Go symbol questions to the `gopls` command line.

### Added
- Skills: `go-coding` gains a *Symbol questions* section and routing-table row: a language-server tool rooted in the checkout being changed, else `cd <checkout> && gopls workspace_symbol -matcher casesensitive`, its first field passed to `references`, `implementation` or `call_hierarchy`; `grep`, said so, when `gopls` is missing, refused or exits non-zero.
- Skills: `go-layout` states that adding a method to an exported interface breaks its implementers, and lists them with `gopls implementation` from the checkout being changed first.
- Scripts: `scripts/hooks-test.sh` checks that the session-start banner names `gopls` for symbol lookups and the shell route.
- Skills: `go-idioms` adds generic methods, `encoding/json/v2` for new code (v1 kept in existing code), the standard-library `uuid` package, closing an HTTP response body without draining it, and `net/url`'s `Clone`.
- Skills: `go-idioms` table rows for `strings.CutLast`/`bytes.CutLast`, `embedlit` and `unsafefuncs`.
- Skills: `go-errors` covers `%w` applied to a `*E` whose `E` implements `error`, which `go vet` (`printf`) reports from Go 1.27.
- Skills: `go-concurrency` says what the `goroutineleak` profile misses and what it costs, and keeps secrets out of goroutine labels, which Go 1.27 prints in crash tracebacks.
- Skills: `go-testing` converts `b.N` loops to `b.Loop` by hand (the rewrite was withdrawn), and names `go doc -ex` and the `crypto/tls` `Config.Rand` deprecation.
- Skills: `go-lint-setup` says a `modernize` `disable:` entry naming `fmtappendf` or `waitgroup` no longer disables anything, and keeps formatters on one Go minor after Go 1.27's `gofmt` alignment change.
- Agents: `go-reviewer` flags a hand-rolled drain before `resp.Body.Close()` as by-hand modernization debt, beside `cmp.Or` chains, which no fixer rewrites either.

### Changed
- Skills, agent, Cursor rule, docs: Go 1.27+ is the hard floor (was 1.26.4+); `go-coding`, `rules/go-context.mdc` and `go-reviewer` say a module on an older `go` directive skips what is newer: the compiler rejects newer language features, `go vet` (`stdversion`) newer standard-library symbols, and `go fix` offers only the rewrites the directive allows.
- Skills: `go-idioms` folds *Newer in Go 1.27* into its tables; the Fixer column follows go1.27's `go fix` (`errorsastype`, `atomictypes`, `slicesbackward` ship; `waitgroup` is `waitgroupgo`; `fmtappendf` and `bloop` are gone).
- Skills: `go-idioms` prefers `fmt.Fprintf(w, …)` for writer output (staticcheck QF1012), and `omitzero` over `omitempty` on bool, number, pointer and interface fields, checking types with an `IsZero` method first.
- Skills: `go-idioms` description separates fixer-owned rewrites from newer standard forms no fixer applies.
- Skills: `go-testing` and `go-concurrency` state `synctest.Sleep`, `httptest.NewTestServer` and the `goroutineleak` profile as plain guidance; `go-errors` says `go fix` converts `errors.As`.
- Skills: the `go-coding` route table and the Cursor rule send `encoding/json`, UUIDs and HTTP response bodies to `go-idioms`.
- Scripts: `scripts/validate.py` `GO_FLOOR_MINOR` is `1.27`; CI `.github/workflows/validate.yml` runs the `1.27.x` floor minor only.
- Docs: `AGENTS.md`, `README.md` and `docs/install.md` (go1.27.3) state the 1.27 floor; `docs/authoring.md` records the 2026-10-27 re-read, tracks the release notes and golangci-lint's x/tools snapshot, and tests a fixer before writing its cell.
- Docs, skills: revive citations move to `revive-lint/revive`.
- Skills: `go-coding` description names where a symbol is defined, used, implemented or called as a trigger; the Go and golangci-lint versions move to the body. Orchestrators carry the *Symbol questions* section and the checkout path into every brief.
- Agents: `go-reviewer` finds what a change to an exported identifier, error, interface or paired dispatch affects per *Symbol questions*, and its closing note names the symbols looked up and whether `gopls` or `grep` answered.
- Agents: `go-reviewer` body back under 10,000 characters: repeated instructions and some rationale dropped.
- Agents: `go-reviewer` description opens "Use this agent when", covers `go.mod` and a review of the assistant's own change, and states its triggers in prose instead of repeating the body's examples.
- Cursor rule `rules/go-context.mdc`: carries the router's *Symbol questions* section and row, word for word.
- Hooks: `session-start.sh` banner names `gopls` for symbol lookups, by the plugin or from the shell.
- Docs: `docs/install.md` and `README.md` say `gopls` also runs from the shell for symbol questions; `docs/install.md` lists the read-only `gopls` allow rules; `README.md` subagent briefs give the checkout path; `docs/testing.md` adds the `go-reviewer` check.

## [0.7.0] - 2026-10-19

### Changed
- Agents: `go-reviewer` reviews only `.go` files and `go.mod`; it names the other files in a diff, unread, in its closing not-covered line.
- Skills: the `go-idioms` and `go-lint-setup` descriptions drop what their bodies already say (which tool owns a rewrite; the no-overwrite rule).

## [0.6.2] - 2026-10-06

### Changed
- Skills: `go-idioms` states the Go 1.27 `go fix` changes once, in *Newer in Go 1.27*, which gains a `strings.CutLast`/`bytes.CutLast` row.
- Skills: `go-coding`, `go-errors`, `go-testing` and `go-lint-setup` drop guidance each stated twice.
- Skills: `go-lint-setup` pre-approves `Bash(golangci-lint *)` instead of all of `Bash`.
- Agents: `go-reviewer` description under 1,000 characters and body under 10,000, dropping repeated instructions.
- Cursor rule `rules/go-context.mdc`: the layout row names the same `revive` rules and `gofmt` doc-comment layout as the router.
- Scripts: `scripts/validate.py` fails when the `go-lint-setup` scaffold block and `references/golangci.v2.yml` enable different linters; `--selftest` covers it.

### Fixed
- Hooks: `skill-nudge.sh` delivers the nudge as `hookSpecificOutput.additionalContext` under Claude Code; a `systemMessage` reached only the user, never the model.
- Hooks: `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}`, so a plugin path containing a space no longer splits the command.
- Hooks: `format-on-save.sh` and `AGENTS.md` describe `$CLAUDE_FILE_PATH` as a test override; no host sets it.
- Skills: `go-testing` carries the can-fail control rule its description already promised.
- Agents: `go-reviewer` declares the `Skill` tool and loads `go-coding:go-coding` plus the focused skills before it reviews.
- Docs: `README.md`, `AGENTS.md`, `skills/go-coding/SKILL.md` and `docs/testing.md` say `go-reviewer` loads the skills itself.

## [0.6.1] - 2026-10-01

### Changed
- Docs: `README.md` follows the shared Cadasto plugin layout (badge row, requirements, table of contents, features); each `docs/` page opens with a paragraph naming its reader.
- Docs: `docs/versioning.md` release steps include updating the README version badge.
- Docs: `README.md` drops the Status column from Components and groups its rows by kind.
- Docs: `README.md` moves the dev scripts from Components to Development.
- Docs: `docs/testing.md` lists what `scripts/validate.py` checks in its own subsection, including the three plugin-specific invariants.
- Docs: `docs/testing.md` gives the `/go-lint-setup` triggering test an expected result.
- Docs: `docs/testing.md`, `docs/versioning.md`, and `docs/authoring.md` use one line per paragraph, like `docs/install.md`.
- Docs: `docs/authoring.md` drops "command" from its title; `docs/authoring.md` and `docs/versioning.md` call slash commands skills.

### Fixed
- Docs: `README.md` counts three plugin-specific validator invariants, adding the Google tie-break sentence.
- Docs: `README.md` says `scripts/hooks-test.sh` tests all three hook scripts.
- Docs: `docs/install.md` names the Cursor-only rule among host differences.
- Docs: `docs/testing.md` says to load a working copy with `--plugin-dir`, not install it.
- Docs: `docs/testing.md` says CI installs Python 3 rather than pinning it.
- Docs: `docs/testing.md` says the validator rejects an agent's `allowed-tools:`, not that it requires `tools:`.
- Docs: `docs/authoring.md` renders the Google-internal exclusions as their own paragraph, not as part of the *Best Practices* bullet.

## [0.6.0] - 2026-09-09

### Added
- Skills: `go-layout` — imports in groups with the standard library first, blank imports only in `main` or a test (the `embed` package under `//go:embed` excepted; a justifying comment is revive's alternate in a library), no dot imports (`revive` `blank-imports`/`dot-imports`), and field names in struct literals of types from other packages (`go vet` `composites`).
- Skills: `go-errors` — `MustX` helpers are for package initialisation from constant inputs or a test helper that `t.Fatal`s, never for input that can fail.
- Skills: `go-testing` — `Example` functions with `// Output:` as runnable documentation, advised where feasible rather than one per export (`go vet` `tests`), field names in table-case literals, and comparing stable results rather than serialised bytes or map order.
- Skills: `go-idioms` — a nested `:=` that shadows `err` or `ctx` (the `shadow` analyzer, opt-in), and the redundant `break` at the end of a `switch` case (staticcheck S1023).
- Skills: `go-coding`, `rules/go-context.mdc` — the tie-break order for two valid forms: clarity, simplicity (with least mechanism), concision, maintainability, consistency (Google Go Style Guide).
- Agents: `go-reviewer` — import and literal hygiene and test-fragility dimensions, a shadowed `err` and a `Must` helper on a request path under error swallowing, and the same tie-break order for style findings.
- Scripts: `validate.py --check-links` verifies every cited URL resolves (HEAD, then GET; one retry on a transport error or a 429/503), and `--selftest` exercises that policy against a local server with no network; `.github/workflows/links.yml` runs the live check weekly and on pull requests touching skills, agents, rules, docs, the checker, or the workflow.
- Scripts: `validate.py` checks that the tie-break sentence is identical in the `go-coding` router, the Cursor rule, and `go-reviewer`.

### Changed
- References: the source registry names Google's three documents by weight (Guide, Style Decisions, Best Practices), adds the linter rule catalogues to Tier 3, and records the revision read for each mutable source.
- Docs: `AGENTS.md` and `README.md` follow the registry.

## [0.5.0] - 2026-09-04

Makes the `go-coding` router route. A usage analysis of local session transcripts found the router
loading often and the focused skills almost never, so this release adds a hop table, a post-edit
nudge, trigger-first descriptions and a banner that names the next step. It also shrinks the
surface — `go-linting` merged into `go-lint-setup`, `/go-explain` removed — adds Go 1.27 support on
the existing Go 1.26.4+ floor, and ships a script for measuring adoption.

### Added
- Skill `go-coding` — a "Route, then load" table mapping diff content to the skill to load, and a
  minimum checklist for when a second load is not affordable.
- Skill `go-coding`, agent `go-reviewer` — "Writing for the human": anything a person reads (PR
  text, review findings, a question) states the effect before the mechanism, in plain English, short.
- Hook `hooks/skill-nudge.sh` — after a Go edit, names one skill the edit calls for. Under Claude
  Code it matches only the text the edit adds (`tool_input.new_string`, or `content` for a write),
  not the file and not the deleted text; Cursor passes a path alone, so there it matches the file
  and says so. Once per skill per session, at most three per session; a `systemMessage` under
  Claude Code, a plain line under Cursor.
- Script `scripts/hooks-test.sh` — 28 bash tests over all three hooks, on production-shaped
  payloads, asserting exit status as well as output, with can-fail controls proving the silence
  assertions can actually fail. Runs in CI.
- Script `scripts/usage-report.py` — stdlib-only adoption report from local session transcripts;
  counting rules and the 50% target in `docs/testing.md`.
- Docs `README.md` — implementer and reviewer brief templates for orchestrators, since a subagent
  does not inherit the parent session's skills.
- Skills `go-idioms`, `go-lint-setup` — Go 1.27 hints (generic methods, json/v2-backed
  `encoding/json`, the four new `go fix` modernizers, `stdversion` by default under `go test`) and
  the golangci-lint ≥ v2.13.0 floor for Go 1.27.
- CI `.github/workflows/validate.yml` — Go matrix `1.26.x` + `1.27.x`, `fail-fast: false`; the
  floor leg keeps the strict `go-idioms` Fixer-column check.
- Validation `scripts/validate.py` — hook parity (the same script wired for the equivalent event on
  both hosts, existing and executable, none left unwired) and doc component inventories (every
  shipped skill, agent and hook named where the docs claim to list them).
- Validation `scripts/validate.py --selftest` — rebuilds each structural check's failure case in a
  temporary tree and requires the check to catch it, and to stay quiet once the defect is removed.
  Runs in CI, because a green run over a valid tree says nothing about whether a check still checks.

### Changed
- Skills — descriptions rewritten trigger-first and shortened 10% (4,619 → 4,163 characters).
  Always-on context competes with the session's real work. `go-idioms` in particular no longer
  triggers on "writes or reviews Go", which was nearly every Go turn.
- Skill `go-lint-setup` — absorbs `go-linting`'s config-schema, adoption and upgrade-breakage
  content; re-fronted as "scaffold, adopt, or debug".
- Hook `hooks/session-start.sh` — the banner names the hop and the focused skills, and offers
  `/go-lint-setup` only when the workspace has no golangci-lint config.
- Agent `go-reviewer`, skill `go-coding` — one review seat per diff: where a workflow already has a
  reviewer, that reviewer loads the skills itself instead of `go-reviewer` being dispatched beside it.
- Cursor rule `rules/go-context.mdc` — brought level with the router: the diff→skill mapping, the
  minimum checklist, and the plain-English rule for anything a person reads. Drops the Claude-only
  `${CLAUDE_PLUGIN_ROOT}` reference from a Cursor-only file.
- Skills `go-idioms`, `go-testing` — four Go 1.27 claims corrected against their sources: v1
  `encoding/json` stays the default (the release notes say users are not required to migrate);
  `embedlit` folds a promoted field into the parent literal rather than a post-literal assignment;
  `unsafefuncs` gains the table row its prose already assumed; `stdversion` is dated to when `go
  test` starts running it by default, not to the check's existence. `httptest.NewTestServer` now
  carries its signature.
- Docs `docs/install.md` — `gopls` pin moves to v0.23.x, the line that adds Go 1.27 support.
- Docs `docs/testing.md` — adds the missing `format-on-save` triggering check.
- Skills, agent, Cursor rule, docs — Go 1.26.4+ remains the hard floor; Go 1.27 is supported and its
  additions are flagged as hints. `docs/install.md` recommends the latest 1.27.x patch.

### Removed
- Skill `go-linting` — merged into `go-lint-setup`, the skill the router and banner point at.
- Skill `/go-explain` — one-shot lookups are what the focused skills already do, with the same
  citations and the code in view.

## [0.4.1] - 2026-08-25

Corrects three component defects and the docs that described them: a `PostToolUse` hook timeout that was five hours rather than twenty seconds, a reviewer agent calling itself read-only while holding `Bash`, and `go-lint-setup` offering a migration it had no tool grant to run.

### Changed
- Docs: `README.md` — `go-reviewer` is described as **report-only**, not read-only. Its grant excludes `Write`/`Edit` but includes `Bash` so it can run the linters, which makes no-edit a contract the agent keeps rather than a sandbox that enforces it. `docs/authoring.md` follows. The same wording still stands in `agents/go-reviewer.md` and `skills/go-coding/SKILL.md`.
- Docs: `README.md` — the `validate.sh` comment claimed only "dual-host parity + frontmatter". The validator also checks component paths, kebab-case names, hook configs, that every linter a component teaches is reachable from the reference config, and — with a floor-minor Go toolchain on `PATH` — the `go-idioms` Fixer column against `go tool fix help`. Those last two are now described rather than left invisible.
- Docs: sentence-case H1s in `docs/testing.md`, `docs/versioning.md`, `docs/authoring.md`; "for example" over "e.g."; `docs/testing.md` opens with its subject rather than "There is".
- Docs: `docs/versioning.md`, `AGENTS.md` — release step 8: bump catalog `version` and `source.ref` after tagging.

### Fixed
- Hooks: the `PostToolUse` formatter declared `"timeout": 20000`. Claude Code reads a hook timeout in **seconds** (`hook.timeout * 1000` internally), so that was 5 hours 33 minutes, not 20 seconds — a hung `gofumpt` would have stalled the session instead of being cut off. Now `20`.
- Agents, Skills: `go-reviewer` described itself as **read-only** while declaring `Bash`, which writes. It is **report-only**: the body now says no-edit is a contract it keeps rather than a sandbox that keeps it, and adds an explicit ban on `-w` / `--fix` / any in-place formatter flag, which is the concrete way a reviewer holding `Bash` could edit by accident. `skills/go-coding/SKILL.md` follows.
- Skills: `go-lint-setup` offers to run `golangci-lint migrate` but declared `allowed-tools: Read, Write, Glob` — no `Bash`, so it could not do what it offered. Added `Bash`, matching this repo's own advice-equals-tooling principle.

- Docs: `README.md` had no route to `docs/versioning.md` or `docs/authoring.md` — two of the four contributor documents were unreachable from it. Added a Documentation section listing all four.
- Docs: `claude plugin add` is not a Claude Code command. `README.md`, `docs/install.md`, `docs/versioning.md` (the dogfood release step), and `AGENTS.md` load a local working copy with `claude --plugin-dir <path>`, which applies to that session only.

## [0.4.0] - 2026-08-05

Grounds the standards set on a **Go 1.26.4+ hard floor**, widens `go-layout` to naming + API surface, replaces the pinned golangci-lint version with a pin *policy*, and makes "advice == tooling" machine-checked (taught linters vs the reference config; the `go-idioms` Fixer column vs the floor toolchain's `go tool fix help`).

### Added
- Agents: `go-reviewer` — three review dimensions: **silent dispatch defaults** (pass-through `default` over an internal enum; paired dispatch sites maintained as independent switches), **sensitive-value echo in errors/logs** at a boundary (driver messages quoting stored values, request bodies in wrapped errors), and **comment–code drift** in the diff.
- Skills: `go-errors` — fail-loudly-on-impossible-dispatch rule (loud `default` + `exhaustive` linter or enum-completeness test) and boundary-errors-carry-classification-not-payload rule (pass the class/code, keep the raw message internal).
- Skills: `go-testing` — golden files pin *shape*, not behaviour: pair a golden of an externally executed artefact (SQL, wire requests, rendered configs) with at least one live-execution test.
- Skills: `go-errors` — `errors.AsType[E]` (Go 1.26) leads typed-error inspection, preferred over `errors.As` (`errorsastype` modernizer converts call sites); `%w` goes last unless the sentinel is the sentence; check `Close` on written files (`errors.Join` into a named result); keep the happy path at minimal indentation; never let a panic cross a package boundary.
- Skills: `go-testing` — `t.Context` (1.24), `t.ArtifactDir` (1.26) vs `t.TempDir`, `t.Output`/`t.Attr` (1.25); `t.Setenv`/`t.Chdir`/`cryptotest.SetGlobalRandom` are process-global and unusable under `t.Parallel`; failure messages must carry call/input/got/want; helpers set up, the test body asserts.
- Skills: `go-concurrency` — cancellation causes (`WithCancelCause` + `context.Cause`, `WithTimeoutCause`), `context.WithoutCancel` for work outliving a request, `context.AfterFunc`, prefer-synchronous-APIs, and explicit cleanup over `runtime.AddCleanup`/`SetFinalizer`.
- Skills: `go-idioms` — **Fixer** column naming the owning analyzer per row, audited against Go 1.26.4 `go tool fix help` (plain = in the toolchain's `go fix`; **†** = x/tools/golangci-lint `modernize` only, e.g. `errorsastype`, `bloop`, `atomictypes`, `slicesbackward`); rows for `any`, `omitzero`, `testingcontext`, `stringsseq`, `reflecttypefor`, `fmt.Appendf`; a `go fix` recipe (`-diff` preview, per-fixer `-<name>`/`-<name>=false` selection); new "no fixer automates it" section (`os.OpenRoot`, `crypto/rand.Text`, nil slices, sorted map iteration).
- Skills: `go-layout` — naming (initialism casing, `MixedCaps`, name-length-tracks-scope, receiver names, no `Get` prefix, `<pkg>test` doubles), signatures/API surface (receiver type, in-band errors, named results, option struct vs variadic options, accept interfaces/return concrete types, useful zero value), and doc-comment conventions.
- Skills: `go-linting` — `golangci-lint migrate` for v1 configs, `golangci-lint fmt`, the `linters.exclusions`/`formatters.settings` moves, and `//nolint:<linter> // reason` discipline.
- Lint config: `usetesting`, `nolintlint` + `exhaustive` in `references/golangci.v2.yml`, the `go-linting` block, and `/go-lint-setup` (`exhaustive` was taught by `go-errors`/`go-reviewer` but not shipped).
- Agents: `go-reviewer` — **exported-surface & naming slips** dimension; discarded-`Close`-on-a-written-file folded into resource leaks; `errors.AsType` in sentinel/typed-error breakage.
- Docs: `docs/authoring.md` — "Refreshing the standards baseline (source registry)": tiered source list plus the procedure for re-grounding the skills against current Go practice; **AGENTS.md** points at it for refresh requests.
- Validation: `scripts/validate.py` — two advice == tooling cross-checks: every linter a component teaches (`--enable-only=…` or "the `<name>` linter") must be enabled in `references/golangci.v2.yml`, and the `go-idioms` **Fixer** column is verified against the floor toolchain's `go tool fix help` (plain names must be registered, † names must not be; soft-skips locally without Go). CI (`validate.yml`) now pins Go `1.26.x` alongside Python to run the Fixer check strictly.
- Skills: `go-errors` — terse wrap context (`"new store: %w"`, no `"failed to"` pile-up); `go-layout` — `main` owns process exit (`os.Exit`/`log.Fatal` only in `main`, `run() error` pattern) and `init()` restricted to cheap deterministic setup.
- Skills: `go-coding` router — routes to the `/go-explain` and `/go-lint-setup` user-invoked skills.

### Changed
- Agents: `go-reviewer` — frontmatter `description` converted to prose triggers (was ~313 words of `<example>` blocks); worked scenarios moved to a "When to invoke" body section.
- Skills: `go-coding`/`go-explain` descriptions trimmed to the ~50–75-word always-on budget; skill bodies swept to imperative form (second-person phrasing removed).
- Skills / agent / Cursor rule / docs: **Go 1.26.4+ is now a hard floor** — the "works with 1.25+" framing and the per-idiom "check `go.mod` before applying" hedging are gone from `go-coding`, `go-errors`, `go-idioms`, `go-explain`, `go-reviewer`, `rules/go-context.mdc`, `README.md` and `docs/install.md`. Version annotations (`Since`, "(Go 1.24)") stay as provenance.
- Skills: `go-linting`, `/go-lint-setup`, `references/golangci.v2.yml` — no blessed golangci-lint version anywhere; replaced with a pin *policy* (exact version, one source of truth, `golangci-lint-action` `version:` input, automated bump PR, `--fix`-then-triage on bump) and upstream's warning against `go install`/`tool`-directive installs.
- Docs: `docs/authoring.md` — refresh procedure gains the hard-floor rule, "never hardcode a tool version in a component", and "run the tool, don't read about it" (floor-toolchain `go tool fix help` is the authority for shipped fixers; the Tier 3 registry now marks pkg.go.dev's modernize page as x/tools *tip* — source for † rows only).
- Skills / Cursor rule: `go-layout` widens from project layout to layout **+ naming + API surface**; the `go-coding` router and `rules/go-context.mdc` route naming/doc-comment/API-shape questions there and name `revive` as the deterministic backstop.
- Skills: labelled Go 1.27 forward notes (draft, expected Aug 2026) only where they change advice — `goroutineleak` on by default, `synctest.Sleep` + `httptest.NewTestServer`, † fixers graduating into `go fix`, `encoding/json/v2`.

## [0.3.0] - 2026-07-01

Retargets the standards baseline to **Go 1.26** (1.26.4+) while keeping version-gated guidance valid for 1.25 modules.

### Added
- Skills: `go-idioms` — `new(expr)` row (Go 1.26 pointer/optional-field initialization) and a note on self-referencing generic type parameters.
- Skills: `go-testing` — `testing/cryptotest.SetGlobalRandom` for deterministic crypto tests (Go 1.26); note that the pre-1.25 `GOEXPERIMENT=synctest` (`synctest.Run`) API was removed in Go 1.26.
- Skills: `go-concurrency` — experimental `goroutineleak` profile in `runtime/pprof` (Go 1.26) as a toolchain-native complement to `goleak`.

### Changed
- Skills / agent / Cursor rule: standards baseline moved from Go 1.25 to **Go 1.26** in `go-coding`, `go-idioms`, `go-linting`, `go-explain`, the `go-reviewer` agent, and `rules/go-context.mdc`; all keep working against 1.25 modules via the `Since`/`go.mod` version-gating already in `go-idioms`.
- Skills: `go-idioms`, `go-linting`, `go-coding`, `rules/go-context.mdc` — frame `go fix ./...` as the canonical modernizer runner on Go 1.26 (rewritten atop the analysis framework), with `golangci-lint --enable-only=modernize` for CI reproducibility and older toolchains.
- Docs: `docs/install.md` and `README.md` — minimum host toolchain raised to **Go 1.26.x** (1.26.4+); tarball example updated to `go1.26.4`; `gopls` pin moved to `v0.22.x` (the line that adds Go 1.26 support).
- Manifests: `version` → `0.3.0` in both `.claude-plugin/plugin.json` and `.cursor-plugin/plugin.json`.

## [0.2.1] - 2026-06-18

### Added
- Docs: `docs/install.md` — "Host toolchain (minimal requirements)" section (Go 1.25.x plus `gofmt`/`gofumpt`/`goimports`/`gopls`, with install and verify commands); `README.md` gains a **Prerequisites** pointer to it.

### Changed
- Docs: pin the `gopls` install to `@v0.21.1` (verified against Go 1.25.x) in `docs/install.md`.

### Fixed
- Skills / Cursor rule: make the plugin-root `references/golangci.v2.yml` citation resolvable (`${CLAUDE_PLUGIN_ROOT}/references/…` / `../../` / Glob); the bare path failed a first Read. `go-lint-setup` inlines it, unchanged.

## [0.2.0] - 2026-06-14

Adds automatic Go formatting on save, and renames the plugin to `go-coding` (install identifier now `go-coding@cadasto`; the repository stays `go-coding-plugin`).

### Added
- Hooks: `hooks/format-on-save.sh` — after a `Write`/`Edit` of a `*.go` file, runs `gofumpt -w` (or `gofmt -w -s`) on that file; host-only, silent no-op if no formatter, exits 0 always. Wired via `hooks/hooks.json` (Claude `PostToolUse`, `matcher: "Write|Edit"`, `${CLAUDE_PLUGIN_ROOT}`) and `hooks/cursor-hooks.json` (Cursor `afterFileEdit`, workspace-relative).

### Changed
- Plugin `name` renamed from `go-coding-plugin` to `go-coding` in both manifests; install/usage identifiers updated across the docs. The repository name, URLs, and local-path examples are unchanged.

## [0.1.0] - 2026-06-13

First tagged release — the full dual-host (Claude Code + Cursor) Go-standards surface: the `go-coding` router skill, six load-on-use standards skills, a context-isolated review agent, two slash commands, a shipped golangci-lint v2 reference config, and a Cursor rule. Pure Markdown + JSON, grounded in Go 1.25 + golangci-lint v2 with cited sources; no MCP backend.

### Added
- Dual-host manifests (`.claude-plugin/plugin.json`, `.cursor-plugin/plugin.json`) with parity-enforced metadata.
- Validation harness: `scripts/validate.py` (manifests, dual-host parity, declared component paths, kebab-case names, hook-config JSON, and skill/agent/command frontmatter — agents must use `tools:` not `allowed-tools:`) and the `scripts/validate.sh` soft-skip wrapper.
- CI: `.github/workflows/validate.yml` (pins Python, strict in CI).
- Community files under `.github/` (issue templates, PR template, Copilot instructions).
- Docs: `docs/install.md` and `docs/testing.md`.
- Skills: `go-coding` router skill — routes each Go topic (formatting, static analysis, idioms, errors, concurrency, testing, layout) to the enforcing tool and the focused `go-*` skill; recommends the `gopls-lsp` plugin. Only its frontmatter `description` is always-on.
- Hooks: host-agnostic `hooks/session-start.sh` (detects `go.mod`/`*.go`, prints one context line, exits 0) wired via `hooks/hooks.json` (Claude, `${CLAUDE_PLUGIN_ROOT}`) and `hooks/cursor-hooks.json` (Cursor, workspace-relative); `.cursor-plugin/plugin.json` now declares the `hooks` path.
- Skills: standards set — `go-errors`, `go-concurrency`, `go-testing`, `go-idioms`, `go-linting`, `go-layout`. Load-on-use; each rule cited and framed around its enforcing linter (`errorlint`, `-race`/`goleak`, `testing/synctest`, `modernize`, golangci-lint v2). Decomposition adapted from `samber/cc-skills-golang` (MIT).
- Agents: `go-reviewer` — context-isolated, read-only Go reviewer for what linters miss (silent error swallowing, goroutine leaks, context misuse, resource leaks, sentinel breakage, unsafe atomics, modernization debt, slog hot-path). Inlined review dimensions, a no-sub-agents guard, untrusted-diff handling, and severity-ranked output; declares `tools:` (read-only), never `allowed-tools:`.
- Slash commands (user-invoked skills): `/go-explain` (explain a Go idiom/standard/tool — modern form, enforcing linter, cited source) and `/go-lint-setup` (scaffold the reference golangci-lint v2 config into a repo; won't overwrite an existing config without asking).
- References: `references/golangci.v2.yml` — shipped golangci-lint v2 reference config (`linters.default: standard` plus `modernize`, `errorlint`, `bodyclose`, `rowserrcheck`, `sqlclosecheck`, `noctx`, `contextcheck`, `containedctx`, `perfsprint`, `revive`; formatters `gofumpt` + `goimports`).
- Cursor rule: `rules/go-context.mdc` (`globs: ["**/*.go"]`) mirroring the `go-coding` router; declared via the Cursor manifest's `rules` path.
- Docs: `docs/versioning.md` (SemVer policy + release steps) and `docs/authoring.md` (skill/command/agent/rule authoring conventions, incl. the frontmatter colon-space gotcha).
