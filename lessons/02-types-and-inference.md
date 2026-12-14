# 2. Types and inference

Start GHCi with `cabal repl lib:learn-haskell`:

```haskell
import LearnHaskell.Streams (iterateStream)
:type map
:type map (+1)
:type iterateStream
take 4 (iterateStream (++ "!") "hi")
```

`iterateStream :: (a -> a) -> a -> [a]` in
[`Streams.hs`](../src/LearnHaskell/Streams.hs) says it needs a step from
`a` to `a` and a starting `a`. It returns a list of that same type,
without knowing what `a` is. This is *parametric polymorphism*. You
can read the arrows from the right:
`(a -> a) -> (a -> [a])`. Applying only the step creates a function
waiting for a seed; that's currying and partial application.

Haskell's type inference descends from Hindley–Milner: uses of a name
constrain its type, and eligible bindings can be generalized. GHC
extends this with features including type classes, which is why
`map (+1)` has a numeric constraint. Type signatures are still useful
as documentation and as promises the compiler checks.

Java has static generics and local `var` inference, but normally
spells out method signatures and doesn't curry multi-argument methods.
JavaScript and Ruby resolve such operations at runtime. Python can add
annotations and use an external type checker; the Python interpreter
does not enforce them.

**Try it:** Check `:type iterateStream (++ "!")` and then apply it to
`True`. Read the expected and actual types in GHC's error. Why can the
same original function also produce a stream of numbers?
