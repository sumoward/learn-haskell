# Topics and Structure

| Source | What to follow |
| --- | --- |
| [Parser.hs](https://github.com/sumoward/learn-haskell/blob/master/src/LearnHaskell/Parser.hs) | `Parser a` and `runParser` thread input and position; parser instances combine smaller rules. |
| [Expr.hs](https://github.com/sumoward/learn-haskell/blob/master/src/LearnHaskell/Expr.hs) | `Expr` is syntax; `Value` is runtime data. `Pretty` gives reader-facing representations without inspecting a stream. |
| [ExprParser.hs](https://github.com/sumoward/learn-haskell/blob/master/src/LearnHaskell/ExprParser.hs) | `parseExpr` composes grammar levels, from conditionals and bindings down to atoms. |
| [Eval.hs](https://github.com/sumoward/learn-haskell/blob/master/src/LearnHaskell/Eval.hs) | `evalText` connects parsing to `eval` and formats errors. `defaultEnv` installs the stream sources and curried built-ins. |
| [Streams.hs](https://github.com/sumoward/learn-haskell/blob/master/src/LearnHaskell/Streams.hs) | `naturals`, `fibs`, and `primes` are infinite lists. `collatz` emits steps up to 1 if the sequence reaches it. |
| [Json.hs](https://github.com/sumoward/learn-haskell/blob/master/src/LearnHaskell/Json.hs) | `parseJson` describes JSON on the same parser primitives; `prettyJson` formats the result. |
| [app/Main.hs](https://github.com/sumoward/learn-haskell/blob/master/app/Main.hs) | CLI flags and the REPL do I/O; the library has no terminal dependency. |
| [test/Main.hs](https://github.com/sumoward/learn-haskell/blob/master/test/Main.hs) | The base-only harness exercises normal results, empty inputs, and errors. |

Trace `take 5 primes`: the parser produces nested `EApp` nodes, the
evaluator looks up a curried `VBuiltin` and a `VStream`, and `take`
pulls five values into a printable `VList`. It doesn't need the rest
of the producer.

The library also has two intentionally distinct error layers:
`ParseError` points to an input line and column, whereas `EvalError`
describes a failure evaluating a valid syntax tree.
