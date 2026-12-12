# Installing the Go Coding Plugin

This page is for anyone installing, updating, or dogfooding the plugin: the Claude Code marketplace install, a local working copy for development, Cursor, and the Go toolchain the hooks expect on the host. The plugin is distributed for both [Claude Code](https://docs.claude.com/en/docs/claude-code/plugins) (`.claude-plugin/`) and [Cursor](https://cursor.com/docs/plugins) (`.cursor-plugin/`). Both hosts share the skill, agent, and reference content; only the manifests, the hook configs, and the Cursor-only rule in `rules/` differ. The plugin is pure Markdown + JSON, so there is no build step and **no MCP server** to wire up.

## Claude Code

### Install (from the Cadasto marketplace)

```text
/plugin marketplace add Cadasto/plugin-marketplace
/plugin install go-coding@cadasto
```

The marketplace name is `cadasto`, so the plugin is addressed as `go-coding@cadasto`.

### Load a local working copy (for development)

```bash
claude --plugin-dir /path/to/go-coding-plugin
```

`--plugin-dir` loads the plugin from disk for **that session only**, which makes it the right tool for dogfooding an unreleased working copy. It is repeatable (`--plugin-dir A --plugin-dir B`) and also accepts a `.zip`.

Claude Code has **no `plugin add` subcommand**. `claude plugin install` resolves names from a configured marketplace, not filesystem paths, and `claude plugin marketplace add <path>` expects a marketplace manifest (`.claude-plugin/marketplace.json`), which a single-plugin repository like this one does not have. For a persistent install, use the marketplace.

### Inspect / update

```bash
claude plugin validate .           # manifest + component structure
claude plugin details go-coding    # component inventory + projected token cost
```

```text
/plugin marketplace update cadasto
/plugin update go-coding
```

Restart the session for an update to take effect.

## Cursor

Add this repository as a plugin (Cursor **Settings → Plugins**, via Git URL or local path). The repo root contains `.cursor-plugin/plugin.json`, which declares the `skills`, `agents`, `rules`, and `hooks` paths. After changing content locally, reload or reinstall the plugin so Cursor picks it up.

## Host toolchain (minimal requirements)

Installing the plugin itself needs no Go toolchain, because the plugin is pure Markdown + JSON. Its **enforcement** layer only delivers value when the standard Go tools are on the host `PATH`: the `format-on-save` hook shells out to a formatter, the golangci-lint v2 reference config lists `gofumpt`/`goimports` as formatters, and the recommended official `gopls-lsp` plugin (`@claude-plugins-official`) drives `gopls`, which the skills and `go-reviewer` also run directly from the shell for symbol questions. The plugin targets **Go 1.27+** and golangci-lint v2 as a hard floor: it carries no fallback guidance for 1.26 or older; a module on an older `go` directive skips what is newer than it: the compiler rejects newer language features, `go vet`'s `stdversion` check newer standard-library symbols, and `go fix` offers only rewrites the directive allows.

At minimum the host should provide:

| Tool | Provided by | Used for | If missing |
|------|-------------|----------|------------|
| **Go 1.27+** | [go.dev/dl](https://go.dev/dl/) / package manager | everything; satisfies a `go.mod` `go 1.27.x` directive or any older one; `go fix ./...` runs the modernizers | no toolchain at all |
| **`gofmt`** | the Go distribution | `format-on-save.sh` fallback (`gofmt -w -s`) | n/a: always ships with Go |
| **`gofumpt`** | `go install` | `format-on-save.sh` primary (`gofumpt -w`), stricter gofmt superset | hook degrades to `gofmt` |
| **`goimports`** | `go install` | `goimports` formatter in the golangci-lint v2 config (import grouping/pruning) | import-group formatting skipped |
| **`gopls`** (v0.24.x) | `go install` | the `gopls-lsp` plugin (defs/refs/diagnostics/rename/vulncheck); also run from the shell (the router's `gosym`, or `gopls references`, `implementation`, `call_hierarchy`) where the LSP tool cannot reach: a git worktree, a subagent | no code intelligence; symbol questions fall back to `grep` |
| **`govulncheck`** | `go install`, or a `go.mod` `tool` directive | the router's *Modules, dev tools and known vulnerabilities*: reports the known vulnerabilities the code can reach; `go-reviewer` runs it on a dependency change | no vulnerability scan from the shell or in a subagent |

### Install / upgrade Go (official tarball, Linux)

Pick the latest **1.27.x** patch (**go1.27.4** at time of writing) from <https://go.dev/dl/> and the build matching your platform (`linux-amd64` shown); the plugin's floor is **Go 1.27**:

```bash
# replace the version with the current latest 1.27.x patch (go1.27.4 at time of writing)
curl -fLO https://go.dev/dl/go1.27.4.linux-amd64.tar.gz
sudo rm -rf /usr/local/go                                  # remove any prior install (don't overlay)
sudo tar -C /usr/local -xzf go1.27.4.linux-amd64.tar.gz
export PATH=$PATH:/usr/local/go/bin                        # add to your shell profile if not already present
go version                                                 # → go version go1.27.4 linux/amd64
```

> macOS/Windows or a package manager (Homebrew `go`, `winget`, distro packages) work equally well. The only requirement is that `go version` reports **1.27 or newer**. `gofmt` is included in every Go distribution, so nothing extra is needed for the hook's fallback path.

### Install the supporting tools

`go install` drops binaries in `$(go env GOPATH)/bin` (default `~/go/bin`); make sure that directory is on your `PATH`. Run these **after** Go is in place so they compile against your installed toolchain (1.27+):

```bash
go install mvdan.cc/gofumpt@latest                    # stricter gofmt superset (hook primary)
go install golang.org/x/tools/cmd/goimports@latest    # import grouping / pruning
go install golang.org/x/tools/gopls@v0.24.0           # language server for the gopls-lsp plugin, and the symbol-query CLI (pinned: v0.24.x, current at time of writing; v0.23 was the first line with Go 1.27 support; use @latest for the newest patch)
go install golang.org/x/vuln/cmd/govulncheck@latest   # known-vulnerability scan of the code paths a module reaches
```

Verify:

```bash
go version            # → 1.27.x
command -v gofmt      # ships with Go (in GOROOT/bin)
gofumpt --version
command -v goimports  # goimports has no --version flag
gopls version        # → golang.org/x/tools/gopls v0.24.x
govulncheck -version
```

Subagents, `go-reviewer` included, run under the session's permission rules, so an unapproved `gopls` call can be refused and the lookup falls back to `grep`. To avoid that in Claude Code, allow the read-only queries in your settings: `Bash(gopls workspace_symbol *)`, `Bash(gopls definition *)`, `Bash(gopls references *)`, `Bash(gopls implementation *)`, `Bash(gopls call_hierarchy *)`. Leave out `gopls rename`, `format` and `imports`, which can write files. The router's read-only helper, `gosym`, is a bare command in Claude Code, which puts the plugin's `bin/` on the Bash tool's `PATH` (after your own entries, in subagents too): allow it with `Bash(gosym *)`, a rule that survives plugin updates. Cursor has no such folder, so there the session banner names the helper by its absolute path, `skills/go-coding/scripts/gosym` in the plugin install.

These are **host-only** dev tools; the plugin still works without them (the format hook degrades to `gofmt`, then to a silent no-op). Full-tree `golangci-lint` runs separately (often in a pinned container), so it does not depend on these host binaries. On the Go 1.27 floor, that container/pin needs **golangci-lint ≥ v2.13.0** (released 2026-08-19, the release that added Go 1.27 support); see the [golangci-lint v2.13.0 changelog](https://golangci-lint.run/docs/product/changelog/#2130). Anything older predates 1.27 support.

## Hooks

The plugin ships four host-agnostic hooks (Claude `hooks/hooks.json`, Cursor `hooks/cursor-hooks.json`):

- **`session-start.sh`**: on session start, detects a Go workspace (`go.mod`/`*.go`) and prints one standards line. Under Cursor, which runs a plugin hook from the plugin install, it inspects `CURSOR_PROJECT_DIR` and prints the line as JSON `additional_context`.
- **`format-on-save.sh`**: after each edit of a `*.go` file (Claude `PostToolUse` on `Write`/`Edit`; Cursor `afterFileEdit`), runs **`gofumpt -w`** on that file, or **`gofmt -w -s`** when `gofumpt` is not installed. It is **host-only** (no container round-trip), **edits the file in place**, and is a **silent no-op** when no Go formatter is on `PATH`, so it needs Go (which ships `gofmt`) or `gofumpt` on the host. It never blocks an edit. This is per-file formatting only; run `golangci-lint` and your tests via CI/`make` for full-tree checks. `afterFileEdit` is the right Cursor event: it fires for every agent edit and the script only rewrites the file.
- **`skill-nudge.sh`**: after each edit of a `*.go` file (Claude `PostToolUse` on `Write`/`Edit`; Cursor `postToolUse`, matcher `Write|StrReplace`), names one matching go-coding skill for that edit (a `_test.go` file → `go-testing`; goroutine/channel/`sync`/`atomic`/`errgroup` content → `go-concurrency`; `fmt.Errorf`/`errors.*` → `go-errors`), once per skill per session. Claude Code gets `hookSpecificOutput.additionalContext` naming `go-coding:<skill>`. Cursor gets `additional_context` naming `/<skill>`. It never blocks an edit.
- **`symbol-nudge.sh`**: after a search (Claude `PostToolUse` on `Grep`, and on `Bash` for a `grep` or `rg` command through the handler's `if` filter; Cursor `postToolUse`, matcher `Grep|Shell`), checks whether the search asks a Go symbol question: a `func` or `type` declaration, or a single identifier, inside a Go module and not limited to documents, SQL or configuration; a `grep` behind a pipe, a standard package's call (`fmt.Errorf`) and `func Test` are text searches. If so it names the `gosym` call that answers it, with the module's folder and the name filled in (`def` for a declaration, `callers` for a call, `refs` otherwise). One hint per name and at most three per agent in a session, subagents counted apart; a text search gets nothing. The search has already run and the hook never blocks one. It runs no command on the way to a "no", which takes about 10 ms.

> **Cursor.** `afterFileEdit` documents no output fields, so the nudge runs on `postToolUse`, whose `additional_context` Cursor injects after the tool result. Cursor builds before 3.9.8 accepted that field without passing it to the model ([Cursor forum](https://forum.cursor.com/t/posttooluse-hooks-additional-context-not-injected-into-agent-model-context/158168)); there each nudge is spent unseen. Cursor documents `tool_input` for its Shell tool only. Edits have been reported as `StrReplace` with `path` and as `Write` with `file_path` and `content`, so the matcher names both tools and the scripts read either key; if your build reports edits differently, adjust the matcher in `hooks/cursor-hooks.json` and the path extraction in the two edit hooks. A relative path is joined to `CURSOR_PROJECT_DIR`. The symbol nudge reads `pattern` from a `Grep` call and `command` from a `Shell` call; it has been run against those payload shapes only in `scripts/hooks-test.sh`, not in a Cursor build.
>
> Cursor's third-party import (Settings → Agents → Third-Party Imports, on by default) can also run hooks from Claude Code plugins ([docs](https://cursor.com/docs/reference/third-party-hooks), [forum](https://forum.cursor.com/t/cursor-agent-imported-claude-code-plugin-hooks-get-a-cursor-shaped-payload-so-pretooluse-gates-fail-open/173171)). With this plugin installed in both editors, Cursor may run its hooks twice; turn the import off, or install the plugin in one editor only.
