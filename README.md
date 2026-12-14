# Learn Haskell: build an expression interpreter

[![CI](https://github.com/sumoward/learn-haskell/actions/workflows/ci.yml/badge.svg)](https://github.com/sumoward/learn-haskell/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Day 4 of the Language-a-Day series. Build a small expression interpreter
and a JSON formatter on the same parser library, written from scratch
using only Haskell's `base` package. In the REPL, you can inspect the
syntax tree, evaluate a closure, or take five primes from an infinite list.

## Why Haskell?

- **Parser combinators:** A parser is a value you can combine with other
  parsers. Instead of advancing a shared cursor in JavaScript, Java,
  Python, or Ruby, each combinator receives the current input and returns
  a result with the remaining input, or a positioned error.
- **Algebraic data types and type classes:** An expression is one of a
  fixed set of shapes. Think Java sealed types rather than JavaScript
  objects, Python dictionaries, or Ruby hashes with agreed-upon keys.
  `Pretty` provides one operation for several types without requiring
  them to inherit from a common class.
- **Laziness:** `take 8 fibs` works on an ordinary infinite list.
  JavaScript and Python generators, Java streams, and Ruby lazy
  enumerators offer similar demand-driven iteration, but require
  choosing a different abstraction from an ordinary eager list.
- **Pure core, explicit effects:** Parsing and evaluation turn inputs
  into values and errors. Only the CLI reads or writes a terminal, and
  its type says `IO`. In the other four languages an ordinary function
  signature generally doesn't tell you whether it performs I/O.

## Clone and run

You'll need GHC 9.6.7+ and Cabal 3.10+ (the `cabal-install` tool).
[GHCup](https://www.haskell.org/ghcup/) can install both; CI uses GHC
9.6.7 and Cabal 3.10.3.0. There are no third-party Haskell dependencies.

```sh
git clone https://github.com/sumoward/learn-haskell.git
cd learn-haskell
cabal build all --enable-tests
cabal test all --test-show-details=direct
cabal run learn-haskell -- --demo
cabal run learn-haskell -- --eval 'take 5 (map (\x -> x * x) nats)'
cabal run learn-haskell -- --json '{"language":"Haskell","topics":["types","laziness"]}'
cabal run learn-haskell -- --eval "$(cat examples/demo.expr)"
cabal run learn-haskell -- --json "$(cat examples/sample.json)"
cabal run learn-haskell -- --repl
```

The square-number expression prints `[0, 1, 4, 9, 16]`. The interpreter
uses `Double` for expression numbers; the JSON formatter preserves the
exact spelling of numbers instead of rounding them. The REPL also starts
when you omit `--repl`. Enter the following one line at a time (the
`haskell>` prompt is not part of the input):

```text
haskell> :help
haskell> :ast 2 + 3 * 4
haskell> :json {"day":4}
haskell> :env
haskell> take 5 primes
haskell> :quit
```

The showcase REPL runs the project’s small expression language, not
Haskell itself. To try Haskell code and inspect its types, use
`cabal repl lib:learn-haskell` to launch GHCi.

## Learning path

Each lesson starts with something to run or inspect and ends with an
experiment. The table tells you which console to use.

| Lesson | First experiment |
| --- | --- |
| 1. [Thinking in Haskell](lessons/01-thinking-in-haskell.md) | Showcase REPL: `let x = 4 in if x > 2 then x * x else 0` |
| 2. [Types and inference](lessons/02-types-and-inference.md) | GHCi: `:type map` |
| 3. [Algebraic data types](lessons/03-algebraic-data-types.md) | Showcase REPL: `:ast 2 + 3 * 4` |
| 4. [Type classes](lessons/04-type-classes.md) | GHCi: `:type pretty` after importing `LearnHaskell.Expr` |
| 5. [Higher-order functions](lessons/05-higher-order-functions.md) | Showcase REPL: `map (\x -> x * x) (range 1 5)` |
| 6. [Laziness and streams](lessons/06-laziness-and-streams.md) | Showcase REPL: `take 8 fibs` |
| 7. [Functors and applicatives](lessons/07-functors-and-applicatives.md) | GHCi: build a two-item parser with `<$>` and `<*>` |
| 8. [Monads and do notation](lessons/08-monads-and-do-notation.md) | Trace `evalText` from parsing to evaluation |
| 9. [Parser combinators](lessons/09-parser-combinators.md) | Showcase REPL: compare `:ast 10 - 3 - 2` and `:json [1,]` |
| 10. [Tooling and architecture](lessons/10-tooling-and-architecture.md) | Run the test suite, then follow one expression from the CLI to the evaluator |

## How the project fits together

```text
expression text -> parseExpr -> Expr -> eval defaultEnv -> Value
JSON text       -> parseJson -> JsonValue -> prettyJson -> formatted text
```

- [`Parser.hs`](src/LearnHaskell/Parser.hs) threads input, line and
  column through parsers and defines their `Functor`, `Applicative`,
  `Alternative`, and `Monad` instances.
- [`ExprParser.hs`](src/LearnHaskell/ExprParser.hs) composes those
  parsers into precedence levels. [`Expr.hs`](src/LearnHaskell/Expr.hs)
  defines the AST, runtime values, errors, and `Pretty`.
- [`Eval.hs`](src/LearnHaskell/Eval.hs) evaluates syntax trees, captures
  lexical environments in closures, and exposes built-ins such as
  `take` and `map`. [`Streams.hs`](src/LearnHaskell/Streams.hs)
  supplies the lazy sequences behind `nats`, `fibs`, and `primes`.
- [`Json.hs`](src/LearnHaskell/Json.hs) reuses the parser library for
  JSON, with its own numeric grammar and a separate formatter.
- [`app/Main.hs`](app/Main.hs) handles flags and terminal I/O.
  [`test/Main.hs`](test/Main.hs) checks the pure core with a small
  base-only test harness. [`examples/`](examples/) contains inputs for
  the two command-line modes.

[CI](.github/workflows/ci.yml) builds with warnings as errors, runs the
suite, and executes the demo on Linux and macOS.

See the [GitHub Wiki](https://github.com/sumoward/learn-haskell/wiki)
for the setup guide and notes on building this with an agent. The
[`wiki/`](wiki/) directory contains the source pages so they are
readable here even before the hosted wiki is initialized.

## Documentation

- [Wiki seed pages](wiki/Home.md), including [AI Lessons Learned](wiki/AI-Lessons-Learned.md) — to be published to the GitHub wiki
- [Contributing](CONTRIBUTING.md)
- [Security policy](SECURITY.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)

## Licence

MIT — see [LICENSE](LICENSE).
