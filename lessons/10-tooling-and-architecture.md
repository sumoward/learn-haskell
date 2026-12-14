# 10. Tooling and architecture

From the repository root:

```sh
ghc --version
cabal --version
cabal build all --enable-tests
cabal test all --test-show-details=direct
cabal run learn-haskell -- --demo
```

GHC compiles the Haskell. Cabal reads
[`learn-haskell.cabal`](../learn-haskell.cabal) and determines how
to build the library, the CLI, and the test program. The project
enables `-Wall -Werror` and additional warnings. A non-exhaustive
pattern or an accidental name shadow can stop the build; behavior
such as operator precedence or forcing only a stream prefix still
needs tests.

Follow `--eval 'take 5 primes'` from [`Main.hs`](../app/Main.hs)
to `evalText` in [`Eval.hs`](../src/LearnHaskell/Eval.hs). The
application reads arguments and prints the result, while parsing,
evaluation, and formatting stay pure. [`test/Main.hs`](../test/Main.hs)
can call the library directly without launching a separate process.
[The CI workflow](../.github/workflows/ci.yml) adds a CLI smoke run
on Linux and macOS to check that the pieces are wired together.

Think of the division between GHC and Cabal as roughly `javac` versus
Maven or Gradle. JavaScript's npm scripts, Python's package tooling,
and Ruby's Bundler or Rake can also orchestrate checks, but the
Haskell compiler has the project's static types before any test
starts. The pure core and I/O shell are architectural choices in
all four languages; Haskell also makes their boundary visible in
function types.

**Try it:** In a scratch edit, rename a parameter in the test helper
`isLeft` to `result` (already a top-level name). Run the build, read
the shadowing diagnostic, and undo the edit. Compare that compiler
feedback with a deliberately wrong expected output in a test.
