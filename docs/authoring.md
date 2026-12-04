# Skill, agent, and rule authoring conventions

This page is for contributors adding or changing a skill (including a slash-command skill), agent, or Cursor rule, and for anyone refreshing the skills against current Go practice. It expands on the *how* behind [AGENTS.md](../AGENTS.md), which stays authoritative, and it holds the source registry a refresh re-reads. The shipped components are the reference examples.

## Naming and layout

- **Components are kebab-case** and namespaced `<plugin>:<component>` (for example `go-coding:go-errors`); don't repeat the plugin's words in a component name. A component's frontmatter `name` MUST equal its directory (skills) or filename stem (agents); `scripts/validate.py` enforces this.
- `skills/<name>/SKILL.md` (includes user-invoked slash commands) · `agents/<name>.md` · `rules/<name>.mdc`. Shared reference material (for example `references/golangci.v2.yml`) lives in top-level `references/`. The legacy `commands/<name>.md` layout is not used.

## Skill, agent, or rule

- **Skill (auto-invoked)**: a load-on-use procedure or router. Only its `description` is always-on, so keep that lean (the instruction budget is finite). The `go-coding` router + the `go-*` standards skills are the model.
- **Skill (user-invoked / slash command)**: a thin one-shot `skills/<name>/SKILL.md` that also carries `argument-hint` + `allowed-tools`; use `$ARGUMENTS` in the body. Invoked as `/<name>`. See `/go-lint-setup`. (The legacy `commands/` folder is not used.)
- **Agent**: a context-isolated specialist. Use **`tools:`** (a YAML block list), **never** `allowed-tools:`, because in an agent that key is silently ignored and the agent inherits *all* tools. See `go-reviewer` (report-only, no sub-agent dispatch).
- **Cursor rule**: a Cursor-only `.mdc` with `description` / `globs` / `alwaysApply` that mirrors a skill for the Cursor host. See `rules/go-context.mdc`.

## The `description` (the trigger)

For skills the `description` is always-on metadata, so keep it lean (~50–75 words) and in the third person. Give *what + scope*, 3–5 representative triggers ("This skill should be used when…"), and a short "Not for …" anti-trigger. For a slash-command skill it is also the one-line palette entry; pair it with `argument-hint`.

**YAML gotcha:** a `description` value with an unquoted `: ` (colon-space), for example writing `version: "2"` inline, makes a real YAML parser read it as a nested mapping, so the component loads with *empty* metadata (every field silently dropped). `claude plugin validate` catches this, and `scripts/validate.py` guards against it too. Reword or quote the value.

## Body

- **Deterministic beats prose.** Point at the tool that enforces a rule (`gofmt`/`gofumpt`, `go vet`, a `golangci-lint` linter, `modernize`, `go test -race`) rather than re-deriving it. Ground every judgment rule in a cited source (Effective Go, Go Code Review Comments, the Google or Uber style guide, a `go.dev/blog` post, `pkg.go.dev`); do not invent rules.
- Imperative voice; explain *why* a rule matters rather than relying on bare MUST/NEVER. Keep skill bodies focused: the always-on cost is the `description`, and the body loads on use.

## Refreshing the standards baseline (source registry)

When asked to *refresh the skills against current Go practice*, re-read these sources in this order and update the affected skill bodies. Do not refresh from memory, and do not add a rule without a citation. Everything the skills assert should be traceable to one of these.

**Tier 1: normative, always check first**

| Source | URL | What it settles |
|---|---|---|
| Release notes for the baseline version | `https://go.dev/doc/go1.NN` | new APIs/idioms, experiments, removals |
| Release history | <https://go.dev/doc/devel/release> | what is actually *released* versus draft; the baseline claim in AGENTS.md depends on this |
| Package docs | `https://pkg.go.dev/<pkg>` | exact signatures + the "added in go1.NN" annotation for every version gate |
| Effective Go | <https://go.dev/doc/effective_go> | foundational idiom |
| Go Code Review Comments | <https://go.dev/wiki/CodeReviewComments> | the review-rule catalogue (naming, errors, concurrency, API shape) |
| Doc comment syntax | <https://go.dev/doc/comment> | `gofmt`-formatted doc comments, doc links |

**Tier 2: style guides (attribute when a rule comes from one, and name the document)**

- Google Go Style Guide: three documents of different weight, ranked by Google itself; a citation names which one:
  - the *Guide* (<https://google.github.io/styleguide/go/guide>), **normative and canonical**: the five ordered readability principles (clarity, simplicity, concision, maintainability, consistency) and, under simplicity, *least mechanism*. This is the tie-break order the router, the Cursor rule and the reviewer use, as one identical sentence in all three, checked by `scripts/validate.py`.
  - *Style Decisions* (<https://google.github.io/styleguide/go/decisions>), **normative, not canonical**: the reviewer rulebook for naming, commentary, imports, errors, language, common libraries, useful test failures. The main Google source for skill rules.
  - *Best Practices* (<https://google.github.io/styleguide/go/best-practices>), **advisory**: patterns with trade-offs (test doubles, option structs, error structure, shadowing, table-test literals).

  Google-internal guidance is not adopted: flag conventions, Google's own logging library and verbosity levels, protocol-buffer stubs, and CLI library choices.
- Uber Go Style Guide: <https://github.com/uber-go/guide>

**Tier 3: the enforcing tools (this is what keeps "advice == tooling" true)**

- **`go tool fix help` on the floor-version toolchain**: the authority for which fixers `go fix` actually ships (the plain rows in the `go-idioms` **Fixer** column). The `go fix` blog post: <https://go.dev/blog/gofix>
- `modernize` per-fixer docs: <https://pkg.go.dev/golang.org/x/tools/go/analysis/passes/modernize>. These track x/tools **tip**, which is usually ahead of the toolchain, so they are the source for **†** rows and never evidence that a fixer ships in `go fix`
- golangci-lint docs: <https://golangci-lint.run/docs/> · v1→v2 migration: <https://golangci-lint.run/docs/product/migration-guide/> · changelog (for the CI pin): <https://golangci-lint.run/docs/product/changelog/>
- `go.dev/blog` for feature-specific posts (`synctest`, `testing-b-loop`, `slog`, `range-functions`, `examples`)
- **`govulncheck`** docs (flags, exit codes, limitations): <https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck>; Go tool dependencies (`tool` directives): <https://go.dev/doc/modules/managing-dependencies#tools>
- **gopls release notes** for the current line (`https://go.dev/gopls/release/v0.NN.0`): new analyzers and modernizers land in gopls first; its analyzer index is <https://go.dev/gopls/analyzers>
- **Linter rule catalogues**: when a skill says a tool catches something, the rule id or name comes from here, not from memory: `go vet` analyzers <https://pkg.go.dev/cmd/vet>; staticcheck checks <https://staticcheck.dev/docs/checks/>; revive rules <https://github.com/revive-lint/revive/blob/master/RULES_DESCRIPTIONS.md>; errorlint <https://github.com/polyfloyd/go-errorlint>; gofumpt rules <https://github.com/mvdan/gofumpt#added-rules>; the golangci-lint linters index <https://golangci-lint.run/docs/linters/>

**Revision record**: the mutable sources, as last read. A refresh diffs each against its recorded revision first, so it reads what changed rather than everything, then updates this table.

| Source | Revision read | Checked |
|---|---|---|
| Go Code Review Comments (`golang/wiki` mirror, `CodeReviewComments.md`) | `228ca0b` (2026-09-01) | 2026-12-04 |
| Google Go Style Guide (`google/styleguide`, `go/`) | `4e404ae` (2026-11-06) | 2026-12-04 |
| Uber Go Style Guide (`uber-go/guide`) | `1d60a91` (2026-04-15) | 2026-12-04 |
| revive rule descriptions (`revive-lint/revive`, formerly `mgechev/revive`; `RULES_DESCRIPTIONS.md`) | `4fecc5a` (2026-11-11; adds `use-new`, due in revive v1.18.0, not yet in a release or in golangci-lint, so not taught) | 2026-12-04 |
| Go 1.27 release notes (`golang/website`, `_content/doc/go1.27.md`; late entries do land) | `586fb19` (2026-10-02) | 2026-12-04 |
| Go 1.28 draft release notes (`golang/website`, `_content/doc/go1.28.md`; draft, labelled sentences only) | `a774b1d` (2026-12-04) | 2026-12-04 |
| x/tools `modernize` suite as golangci-lint pins it (`go.mod` of the latest golangci-lint release) | x/tools v0.52.0 in golangci-lint v2.15.0 | 2026-12-04 |
| gopls release notes | v0.24.0 | 2026-12-04 |
| Effective Go, doc comment syntax, `cmd/vet`, package docs | versioned with the Go release; read at go1.27.4 | 2026-12-04 |

**Procedure**

1. Confirm the current *released* Go version (release history); a draft `go1.NN` page is not a baseline. Guidance for an unreleased version goes in as one *italic, explicitly labelled* sentence (`*Go 1.NN (draft, expected …)*`), never as a rule.

   **The baseline is a hard floor** (currently **Go 1.27+**): recommend the modern form flat, with no "on 1.NN+ modules prefer…" hedging and no fallback branch for older toolchains. Keep the version annotation (`Since`, "(Go 1.24)"): that is provenance, and it tells a reader on an older module what a bump would buy. When the floor moves, delete the guidance below it.
2. Diff each `go-*` skill against Tier 1 for the baseline and the two prior versions. The common miss is a stdlib API that landed *after* a skill was written (`errors.AsType`, `t.ArtifactDir`).
3. Verify every version gate in `pkg.go.dev`'s "added in" annotation before writing a `Since` cell.
4. Re-check the Tier 3 tool names: a renamed or dropped fixer/linter turns a rule into a wrong command (`waitgroup` → `waitgroupgo`). A registered name can still lack a rewrite its x/tools docs describe (`stringscut` gained `CutLast` in x/tools before the toolchain shipped it), so before writing a Fixer cell for a new idiom, run `go fix -diff` on a small module that uses the old form.

   **Run the tool, don't read about it:** when a floor-version toolchain is available, `go tool fix help` settles fixer names in one command, whereas pkg.go.dev's modernize page tracks x/tools tip, which is usually ahead of what `go fix` ships; same idea for linters (`golangci-lint help linters` on the pinned build). `scripts/validate.py` enforces both halves: every linter taught in components must be enabled in `references/golangci.v2.yml`, and, when a floor-minor Go toolchain is on PATH (CI's matrix installs the floor minor, `1.27.x`; locally it soft-skips with a note on any other minor), the `go-idioms` Fixer column is verified against `go tool fix help`: plain names must be registered, † names must not be. An analyzer a skill teaches as *opt-in* (`shadow` in `go-idioms`) is the deliberate exception to the first half: it is taught together with the config line that switches it on, and is not added to the reference config at a refresh. The floor minor lives in `GO_FLOOR_MINOR` in the script and in the workflow's matrix floor entry (`1.27.x`); move all three (docs baseline included) together.

   **Never hardcode a tool version in a component.** A named `golangci-lint` release rots within weeks and nobody remembers why it was chosen; the skills carry the *pin policy* (pin exactly, one source of truth, automated bump PR) plus the changelog URL, and let the consuming repo own the number. The same goes for `gopls`/`gofumpt` versions outside `docs/install.md`.
5. Keep the two copies of the reference lint config in sync: `references/golangci.v2.yml` and the scaffold block in `go-lint-setup`.
6. Run `python3 scripts/validate.py --check-links`: every cited URL must still resolve; a moved page is fixed in the same refresh.
7. Update the **Revision record** above, then record the refresh in **CHANGELOG.md** under `## [Unreleased]`.

## Dual-host parity

Skills (slash-command skills included) and agents are shared by both hosts. The **Cursor** manifest (`.cursor-plugin/plugin.json`) must declare each component path, plus a `.mdc` mirror wherever a Cursor rule is wanted; **Claude** discovers the default folders automatically. Keep the two manifests' `name`/`version`/`description`/`author` identical (`scripts/validate.py` checks parity), and the Cursor hook command **relative to the plugin install** (`bash hooks/session-start.sh`), never `${CLAUDE_PLUGIN_ROOT}`. A nudge that must reach the model uses Cursor `postToolUse` and `additional_context`. A formatter stays on `afterFileEdit`, which documents no output fields; the validator rejects a script that prints `additional_context` there.

## Before committing

Run `./scripts/validate.sh` and `claude plugin validate .`, then test triggering locally; see [testing.md](testing.md). When adding or renaming a component, sync **AGENTS.md**, **README.md**, and **CHANGELOG.md** in lockstep.
