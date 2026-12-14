# 1. Thinking in Haskell

In the showcase REPL (`cabal run learn-haskell -- --repl`), try:

```text
let x = 4 in if x > 2 then x * x else 0
let x = 4 in [let x = 9 in x, x]
```

The results are `16` and `[9, 4]`. `let` introduces a binding, not an
assignment, and an inner binding doesn't overwrite an outer one. An
`if` also produces a value; only the chosen branch is evaluated.

Open [`Eval.hs`](../src/LearnHaskell/Eval.hs). In `eval`, the `ELet`
case evaluates the binding and passes a new environment
`((name, bound) : env)` to the body. The colon prepends one item to a
list; the old list remains available. The `EIf` case chooses an
expression and calls `eval` on it. Neither branch can print or modify
shared state just by calling `eval`: its type has no `IO`.

JavaScript `const` protects a binding, but not the contents of an
object; Java `final` has a similar distinction for references. Python
and Ruby can rebind local names directly. All four can write pure
functions, and Ruby `if` is already an expression; in Haskell pure
functions and expression-oriented bindings are the default rather than
a convention to observe.

**Try it:** Replace the unreachable branch in the first expression
with `1 / 0`, then make the condition false. Which evaluation reports
division by zero, and which line of `eval` explains why?
