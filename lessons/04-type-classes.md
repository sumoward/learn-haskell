# 4. Type classes

In GHCi (`cabal repl lib:learn-haskell`):

```haskell
import LearnHaskell.Expr
:type pretty
ENum 2 == ENum 2
show (ENum 2)
pretty (ENum 2)
```

The three expressions print `True`, `"ENum 2.0"`, and `"2"`.
`Expr` derives `Eq` for structural equality and `Show` for a debug
representation. The hand-written `Pretty` instances in
[`Expr.hs`](../src/LearnHaskell/Expr.hs) give expressions, runtime
values, and errors different reader-facing formats behind one
operation: `pretty :: Pretty a => a -> String`. `Value` deliberately
does not derive `Eq` or `Show`: it can contain a Haskell function or
an infinite stream.

A Java interface normally belongs to the class hierarchy. Here
`ParseError` is defined in [`Parser.hs`](../src/LearnHaskell/Parser.hs)
but gains its `Pretty` instance separately in `Expr.hs`, with no change
to the data type. Ruby mixins add methods to classes; Python protocols
describe compatible shapes to a type checker. JavaScript often uses
duck typing or explicit formatting functions. A Haskell class
constraint instead says that a specific instance must be available for
the type. `Eq` also illustrates that the operation need not be a
method on a single receiver: it compares two values of the same type.

**Try it:** In the showcase REPL compare `:ast false` with evaluation
of `false`. Then compare `pretty (VStream [])` with
`pretty (VStream (repeat (VNum 1)))` in GHCi. Why do both terminate
and give the same text?
