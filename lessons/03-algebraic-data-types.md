# 3. Algebraic data types

Run `:ast 2 + 3 * 4` in the showcase REPL. Its outer constructor is
`EBin Add`; the right child is `EBin Multiply`. Open
[`Expr.hs`](../src/LearnHaskell/Expr.hs) and find the declaration of
`Expr`.

An expression is a *sum*: it is one of `ENum`, `EBin`, `EIf`, and
the other constructors. Each constructor's fields form a *product*:
`EBin BinOp Expr Expr` carries an operator **and** two subtrees.
[`Eval.hs`](../src/LearnHaskell/Eval.hs) takes those fields apart with
pattern matching. With the project's warning settings an uncovered
case in `eval` is a compile error.

`Maybe a` makes absence explicit: `Nothing` or `Just a`. Looking up a
name in `Env` gives a `Maybe Value`, which `eval` converts into either
`Left (UnboundVariable name)` or `Right value`. Unlike `Maybe`,
`Either e a` can explain why there isn't a value. The parser also uses
`Either`, but its left side is a positioned `ParseError`.

Modern Java sealed interfaces plus records and pattern switches provide
a similar closed set of shapes. JavaScript tagged objects, Python
dataclasses with `match`, and Ruby hashes with `case/in` can express the
same idea, but alone do not give this exhaustiveness guarantee at
compile time.

**Try it:** Compare `:ast []`, `:ast [false]`, and `:ast [false, 3]`.
All are `EList`; which structure inside that constructor tells the
evaluator whether there are elements to visit?
