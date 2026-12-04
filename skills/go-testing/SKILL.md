---
name: go-testing
description: Idiomatic Go testing. This skill should be used when the user writes or reviews Go tests, benchmarks or fuzz targets — any _test.go file, table-driven `t.Run`, a can-fail control proving a guard is mutation-detectable, `t.Parallel` and what cannot run under it, `t.Context`, `t.TempDir` vs `t.ArtifactDir`, `testing.B.Loop`, `Example` functions with `// Output:`, stable comparisons of serialised or map-derived output, `testing/synctest` for time and concurrency, the race detector, goroutine-leak checks, golden files, or failure messages that diagnose. Pair with `go test -race`. Go only; error wrapping belongs to go-errors.
---

# go-testing — Go testing

Deterministic backstop: `go test -race ./...` (non-negotiable for code touching goroutines; wire it
into CI), `go test -bench`, `go test -fuzz`.

## Rules

- **Prove each guard can fail.** A test for a guard (a validation, a bounds check, a refusal) must
  turn red when the guard is deleted or inverted; a test that still passes was never testing it.
  "Temporarily broke it by hand and it failed" is not evidence: commit the case only the guard
  rejects, so the refactor that later drops the guard fails the build.
- **Table-driven tests:** a named-case slice + `t.Run(tc.name, func(t *testing.T){ … })`. Since Go
  1.22 the `tc := tc` copy is unnecessary — drop it (`modernize`/`copyloopvar` flag it).
- **`t.Parallel()`** on independent tests to cut wall-clock; watch for shared mutable state and
  loop-var capture in the parallel body.
- **Process-global helpers are incompatible with `t.Parallel()`** — `t.Setenv` (Go 1.17), `t.Chdir`
  (1.24), and `cryptotest.SetGlobalRandom` (1.26) all mutate process state, so they fail in a
  parallel test *or one with a parallel ancestor*. A table whose cases need env or cwd stays serial;
  pass config explicitly instead where possible. The `usetesting` linter pushes `os.Setenv`/`os.Chdir`
  in tests towards the `t.*` forms (which restore state via `Cleanup`).
- **`t.Context()`** (Go 1.24) for any test needing a `ctx` — it is cancelled just before the test's
  `Cleanup` functions run, so goroutines under test shut down before teardown asserts on them. Use
  it over `context.Background()`; the `testingcontext` modernizer rewrites the old form. Take it
  from the innermost `t`: inside `t.Run`, the subtest's own `t.Context()`, which ends with that
  subtest. Because it is already cancelled when `Cleanup` runs, a cleanup that needs a context uses
  `context.WithoutCancel(ctx)` (keeps the test's values) or `context.Background()`. Do *not*
  use it for a fixture whose lifetime spans tests (a shared server or container started in
  `TestMain`) — that needs its own context.
- **`t.TempDir()` for scratch, `t.ArtifactDir()` (Go 1.26) for evidence.** `TempDir` is removed at
  test end; `ArtifactDir` gives each test a unique directory for output files worth keeping —
  rendered output, protocol dumps, failure snapshots — retained when `go test -artifacts` is passed.
  Don't hand-roll paths under `os.TempDir()`.
- **`t.Output()` (Go 1.25) is an `io.Writer` into the test log** — wire a `slog` handler or a
  subprocess's stdout into it so output interleaves correctly with `t.Log` under `-race` and
  parallel tests, instead of `fmt.Println` escaping to raw stdout. `t.Attr` (1.25) emits structured
  key/value metadata into `go test -json` output.
- **Benchmarks: `for b.Loop() { … }`** (Go 1.24) — it handles timer reset and run scaling; replaces
  `for i := 0; i < b.N; i++` plus manual `b.ResetTimer()`. Convert an old loop by hand: the
  automatic rewrite was withdrawn (golang/go#74967) because a converted loop that pauses the timer
  (`b.StopTimer`) fails with `B.Loop called with timer stopped`, and because `b.Loop`'s overhead
  skewed nanosecond-scale benchmarks by up to 65%. Restructure a loop that pauses the timer, and
  compare results and run time before and after the change.
- **Goroutine-leak detection:** `go.uber.org/goleak` — `goleak.VerifyTestMain(m)` or per-test
  `defer goleak.VerifyNone(t)`.
- **`testing/synctest` (stable since Go 1.25) is the default for time/concurrency tests** — timeouts,
  tickers, retries, `context` cancellation. It runs the bubble on a *fake clock* with deterministic
  scheduling, so "5-second" waits complete in microseconds and flakiness disappears. Wrap with
  `synctest.Test(t, func(t *testing.T){ … })`; `synctest.Wait()` blocks until every goroutine in the
  bubble is durably blocked. Reach for it instead of `time.Sleep`-based polling. (Always
  `synctest.Test` — the pre-stable `synctest.Run` no longer exists.) `synctest.Sleep(d)` (Go 1.27)
  is `time.Sleep(d)` followed by `synctest.Wait()` in one call. For HTTP inside a bubble, use
  `httptest.NewTestServer(t, handler)` (1.27) — an in-memory network, unlike `httptest.NewServer`'s
  real listener; note the `testing.TB` first argument `NewServer` does not take.
- **Fuzzing** (`func FuzzX(f *testing.F)`) for parsers, codecs, and anything consuming untrusted
  bytes. **Golden files** (an `-update` flag writing `testdata/*.golden`) for large structured output.
  A golden pins *shape*, not behaviour — when it records something another system executes (SQL,
  wire requests, rendered configs), pair it with at least one test that executes the artefact for
  real; a snapshot can be stable and wrong.
- **Deterministic crypto tests (Go 1.26):** `testing/cryptotest.SetGlobalRandom(t, seed)` pins a
  deterministic randomness source for the test's duration — reach for it instead of hand-injecting a
  custom `io.Reader` when testing code that draws from `crypto/rand` (process-global: see the
  `t.Parallel` rule above). It also replaces `crypto/tls`'s `Config.Rand`, deprecated in Go 1.27.
- **Failure messages must diagnose without a debugger:** name the call, the input, the result, and
  the expectation — `t.Errorf("Parse(%q) = %v, want %v", in, got, want)` — never a bare
  `t.Error("failed")`. For structs and slices print a diff (`cmp.Diff(want, got)`), not two blobs.
- **Example functions are runnable documentation.** `func ExampleParse()` in a `_test.go` file
  shows in `go doc` and on pkg.go.dev, and `go test` compiles it; end it with a `// Output:` comment
  and `go test` also runs it and compares stdout, so the example cannot rot. Name them `ExampleT`,
  `ExampleT_Method`, `ExampleF_suffix` (lowercase suffix) — `go vet` (`tests`) rejects a malformed
  name. Style Decisions asks for one where feasible — for the entry points a reader meets first — as
  advice, not a per-export rule. `go doc -ex <pkg>` (Go 1.27) lists a package's examples, and
  `go doc <pkg>.ExampleName` prints one with its comments.
- **Name the fields in table-case literals** when a case spans many lines, when adjacent fields share
  a type, or when zero-value fields are left out — `{input: "a,b", sep: ",", want: 2}` reads on its
  own; `{"a,b", ",", 2}` has to be decoded against the struct.
- **Compare stable results.** Output whose exact bytes belong to a package the repo does not own —
  `json.Marshal`, a formatted string, map iteration order — can change under a dependency bump. Parse
  it back and compare values; sort map-derived slices first (`slices.Sorted(maps.Keys(m))`); compare
  structs with `cmp.Diff`, not `reflect.DeepEqual` on their text form. Compressed bytes are the
  sharpest case: Go 1.27's `compress/flate` encoder changed, so `gzip`/`zip`/`zlib`/PNG output
  differs byte-for-byte from 1.26 while decompression is unaffected; compare the decompressed
  content or a digest of it (<https://go.dev/doc/go1.27>).
- **Helpers set up; the test body asserts.** Call `t.Helper()` so a failure points at the caller's
  line, and prefer a helper that *returns* a value or `error` over one that fails internally —
  assertion logic belongs where the case's context is visible. `t.Fatal` in a setup helper is fine;
  in a goroutine use `t.Error` (only the test's own goroutine may call `Fatal`). Stdlib plus small
  helpers is usually enough; `testify` is fine — match the repo, don't mix styles.

## Sources
- synctest — <https://go.dev/blog/synctest>; `testing.B.Loop` — <https://go.dev/blog/testing-b-loop>
- `testing` package (`T.Context`, `T.Chdir`, `T.Output`, `T.Attr`, `T.ArtifactDir`) — <https://pkg.go.dev/testing>; Go 1.22/1.24/1.25/1.26 release notes — <https://go.dev/doc/go1.26>
- Go 1.27 release notes (`synctest.Sleep`, `httptest.NewTestServer`, `go doc -ex`, `compress/flate`, `Config.Rand`) — <https://go.dev/doc/go1.27>; `b.Loop` rewrite withdrawn — <https://go.dev/issue/74967>; `httptest.NewTestServer` — <https://pkg.go.dev/net/http/httptest#NewTestServer>
- Code Review Comments (Useful Test Failures) — <https://go.dev/wiki/CodeReviewComments>; Google Go Style Decisions (Contexts, Examples, Compare stable results, Useful test failures) — <https://google.github.io/styleguide/go/decisions>; Best Practices (Tests, Use field names in struct literals, `t.Error` vs `t.Fatal`) — <https://google.github.io/styleguide/go/best-practices>
- Example functions — <https://go.dev/blog/examples>; `go vet` `tests` analyzer — <https://pkg.go.dev/cmd/vet>
- `testing/cryptotest` (Go 1.26) — <https://pkg.go.dev/testing/cryptotest>
- `go.uber.org/goleak` — <https://pkg.go.dev/go.uber.org/goleak>

---
*Decomposition inspired by [`samber/cc-skills-golang`](https://github.com/samber/cc-skills-golang) (MIT © 2026 Samuel Berthe); rules grounded in the sources above.*
