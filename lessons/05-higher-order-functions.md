# 5. Higher-order functions

Try these in the showcase REPL:

```text
let add = \x -> \y -> x + y in let addTen = add 10 in map addTen (range 1 5)
let x = 10 in let add = \y -> x + y in let x = 99 in add 5
```

They produce `[11, 12, 13, 14]` and `15`. In
[`Eval.hs`](../src/LearnHaskell/Eval.hs), `ELam` makes a `VClosure`
holding the parameter, body, and current environment. `asFunction`
uses that saved environment, not the caller's. `binaryBuiltin`
implements a two-argument built-in by returning a second function
after the first argument arrives.

Now try actual Haskell in GHCi (`cabal repl lib:learn-haskell`):

```haskell
let sumSquares = foldr (+) 0 . map (^ (2 :: Int)) . filter even
sumSquares ([1..5] :: [Int])
```

`(.)` composes right to left: filter even elements, map the square
function over them, and fold the results into `20`. `foldr` applies
its combining function in a right-associated shape, replacing the
empty list with the seed. Here `(+)` needs the recursive result;
a combiner such as `(\x _ -> x)` needn't force it.

JavaScript callbacks and array methods, Java stream lambdas, Python
functions and comprehensions, and Ruby blocks all support this style.
Haskell additionally makes curried functions the default and gives
composition a typed operator rather than chaining methods on a
receiver.

**Try it:** Use `(map (* 3) . filter odd) ([1..6] :: [Int])` in
GHCi, then reverse the order. Explain the intermediate lists even if
the final results happen to match. Replace `(* 3)` with `(+ 1)` to
see why the order matters.
