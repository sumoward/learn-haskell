# 8. Monads and do notation

In [`Eval.hs`](../src/LearnHaskell/Eval.hs), read `evalText`:

```haskell
evalText :: String -> Either String Value
evalText input = do
  expr <- first pretty (parseExpr input)
  first pretty (eval defaultEnv expr)
```

`first pretty` formats the `Left` side, leaving a `Right` alone.
`expr <- ...` is a bind (`>>=`): when parsing succeeds, pass the
expression to the evaluator; when parsing fails, return that error
and don't evaluate. In [`Parser.hs`](../src/LearnHaskell/Parser.hs),
bind also passes the remaining input into the next parser. Unlike
applicative sequencing, bind lets the next operation depend on the
previous result. `chainl1` obtains the combining function from an
operator token before using it on the two subtrees.

[`app/Main.hs`](../app/Main.hs) uses the same notation in `main ::
IO ()`. An `IO a` is a value describing an action that can produce
an `a`. Pure code can combine or return actions; the runtime executes
the program's `main` action. Nothing prints merely because `evalText`
returns a `Right`.

Compare JavaScript promise chaining, Java `Optional.flatMap`,
Python's `try`/`except`, or Ruby's `begin`/`rescue`. Each can express
some kind of sequencing or failure. In Haskell the type chooses
whether bind means short-circuiting an `Either`, threading parser
input, or sequencing effects; `do` is not an exception handler.

**Try it:** Run `1 +` and `1 / 0` in the showcase REPL. Trace which
line of `evalText` produces each error. Why can't the first one reach
`eval`?
