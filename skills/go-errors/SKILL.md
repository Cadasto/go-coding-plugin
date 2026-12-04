---
name: go-errors
description: Idiomatic Go error handling. This skill should be used when the user writes, reviews, or debugs Go error code — wrapping with `%w`, `errors.Is`/`errors.AsType`, sentinel vs typed errors, `errors.Join`, an unchecked `Close`, when panic is legitimate, `Must` helpers, enum-switch dispatch defaults, keeping payload values out of boundary errors and logs, or chasing a swallowed or context-losing error. Pair with the `errorlint` linter. Go only.
---

# go-errors — Go error handling

Deterministic backstop: `golangci-lint run --enable-only=errorlint`, plus `errcheck` (in the
`standard` set) for unchecked errors. Run the tool first; this skill is the judgment around it.

## Rules

- **Wrap with `%w` when the caller may need to inspect the cause** (Go 1.13):
  `return fmt.Errorf("read config %s: %w", path, err)`. Use `%v` *only* to deliberately sever the
  chain (e.g. to avoid leaking an internal error type across an API boundary) — and say so;
  anywhere else `%v` discards the chain and downstream `errors.Is`/`errors.As` silently fail
  (`errorlint` flags it). Put `%w` **last** so the message reads outside-in; a leading `%w` is right
  only when the sentinel *is* the sentence: `fmt.Errorf("%w: %s", ErrNotFound, key)`.
- **Inspect with `errors.Is` (sentinel) / `errors.AsType[E]` (typed)** — never `err == ErrX` or a
  type assertion once any layer wraps, or the result is *sentinel breakage* (the comparison silently
  stops matching). `if perr, ok := errors.AsType[*fs.PathError](err); ok { … }` (Go 1.26): the
  generic form — compile-time-checked target, no pointer to prepare, no reflection, cannot panic on
  a mistyped target. `errors.As` (Go 1.13) is not deprecated and existing call sites are not bugs —
  `go fix` (`errorsastype`) converts them.
- **Don't `%w` a pointer to an error type with value receivers.** `fmt.Errorf("…: %w", p)` where
  `p` is a `*E` and `E` itself implements `error` puts a `*E` in the chain, so `errors.Is` and type
  checks for `E` miss it; wrap `*p`. A pointer-receiver error such as `*fs.PathError` is wrapped as
  the pointer, as usual. `go vet` (`printf`) reports the mistake from Go 1.27. The same split bites
  when a package returns `E{}` in one place and `&E{}` in another: each caller's check matches only
  one of them. Pick one form per error type; gopls's `ptrtoerror` analyzer reports the mix.
- **Sentinel errors** (`var ErrNotFound = errors.New("not found")`) for expected, comparable
  conditions that are part of the API contract — keep the set small and documented.
  **Typed errors** (a struct implementing `error`) when callers need fields (`*PathError`).
- **`errors.Join(err1, err2)`** (Go 1.20) to aggregate independent failures (cleanup, validation)
  — replaces manual concatenation and most third-party multierror use.
- **Never swallow:** no `_ = f()` on an error that matters; no empty `if err != nil {}`. Handle,
  wrap-and-return, or (deliberately, with a comment) ignore.
- **Check `Close` on anything written to.** `defer f.Close()` discards a failed flush — the write
  looks successful and the file is truncated. Capture it into a named result:
  `defer func() { err = errors.Join(err, f.Close()) }()`. `errcheck` flags the discarded form;
  read-only handles are the one safe place to drop it (say so with `_ =`).
- **Check an iterator's error after its loop.** `for sc.Scan() { … }` and `for rows.Next() { … }`
  stop on an error exactly as they stop at the end, so a read failure — or a line longer than the
  `bufio.Scanner` buffer — looks like a short input. Follow the loop with
  `if err := sc.Err(); err != nil` (or `rows.Err()`; `rowserrcheck` flags that one).
  *Go 1.28 (draft, expected February 2027): `go vet` adds `scannererr` and `sqlrowserr`, which
  report both.*
- **Keep the happy path at minimal indentation** — handle the error and return early; no `else`
  after a terminating `if`. Error flow goes in the indented branch, business logic does not.
- **Don't panic across a package boundary.** Errors are the mechanism for anything a caller can
  plausibly hit; panic is for programmer error, API misuse, and genuinely unreachable states. If a
  package uses panic internally for unwinding, `recover` it inside that package and return an error
  — a panic must never escape into a caller.
- **`MustX` is for package initialisation and test helpers, not for input.** A helper that stops the
  program on failure carries the `Must` prefix (`regexp.MustCompile`, `template.Must`) and is called
  while setting up package-level values from constants the author controls; the same prefix fits a
  test helper that stops only the current test with `t.Fatal` (`mustParse(t, s)`). Anything that can
  fail on user input, a file, or the network returns an error instead — a `Must` on a request path
  turns bad input into a crash.
- **Fail loudly on impossible dispatch:** a `switch` over an internal enum/kind gets a `default`
  that returns an error (panic only for the genuinely unreachable) — never a silent pass-through
  that lets a later-added member ride the weakest arm. Pin exhaustiveness with the `exhaustive`
  linter (enabled in the reference config) or a completeness test that iterates the enum.
- **Boundary errors carry classification, not payload:** upstream messages can embed data values —
  a database driver quoting the offending stored value, a validator echoing the request body. At a
  logging or API boundary, pass the stable class/code (e.g. SQLSTATE) and keep the raw message
  internal — the message-content analogue of severing an internal error *type* with `%v`.
- **Add context at each layer, log once at the boundary.** Wrapping at every level *and* logging at
  every level produces duplicate noise — return wrapped, log at the top. Keep the added context
  terse: `"new store: %w"`, not `"failed to create new store: %w"` — "failed to", "couldn't" and
  "unable to" state the obvious and pile up (`failed to x: failed to y: …`) as the error climbs the
  stack. Name the action that failed, so a function with several steps says which one did
  (`"load certificate: %w"`, `"verify signature from %s: %w"`), and leave out what the cause already
  prints (an `os` error already names the path).
- **Error strings:** lowercase, no trailing punctuation (they get wrapped): `"cannot parse %q"`.

## Sources
- Go 1.13 errors — <https://go.dev/blog/go1.13-errors>; `errors.AsType` (Go 1.26) — <https://pkg.go.dev/errors#AsType>; `printf` vet check on `%w` of `*E` — <https://go.dev/doc/go1.27>
- Code Review Comments (Error Strings, Handle Errors, Indent Error Flow, Don't Panic) — <https://go.dev/wiki/CodeReviewComments>
- Google Go Style Decisions (Must functions, Returning errors, Error strings, Handle errors, In-band errors, Don't panic) — <https://google.github.io/styleguide/go/decisions>; Best Practices (Error handling, Adding information to errors, Panics, `%w` placement) — <https://google.github.io/styleguide/go/best-practices>
- `bufio.Scanner.Err` — <https://pkg.go.dev/bufio#Scanner.Err>; gopls analyzers (`ptrtoerror`) — <https://go.dev/gopls/analyzers>; Go 1.28 draft release notes (`scannererr`, `sqlrowserr`) — <https://go.dev/doc/go1.28>
- Uber Go Style Guide (Errors) — <https://github.com/uber-go/guide>
- `os.File.Close` returns write errors — <https://pkg.go.dev/os#File.Close>

---
*Decomposition inspired by [`samber/cc-skills-golang`](https://github.com/samber/cc-skills-golang) (MIT © 2026 Samuel Berthe); rules grounded in the sources above.*
