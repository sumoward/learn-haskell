# Learning Notes

Follow the [ten-lesson path](https://github.com/sumoward/learn-haskell#learning-path) for the full tour.
Use the showcase REPL for the small expression language and GHCi to
try Haskell code from the lessons.

| If you already know… | Connect it to… | Notice the difference |
| --- | --- | --- |
| JavaScript array methods and promises | `fmap` and sequencing | The type of the wrapper determines what mapping or binding does. |
| Java sealed types and interfaces | `Expr` and `Pretty` | Constructors form a closed set, but instances can be written separately from the data declaration. |
| Python generators and type hints | Lazy lists and type inference | The producer uses an ordinary list; GHC checks the inferred types before running it. |
| Ruby blocks and mixins | Higher-order functions and type classes | Curried functions are values, and a type-class constraint is checked without adding methods to the data type. |

## Three useful comparisons

1. Run `:ast 10 - 3 - 2` to see left association. Then evaluate
   `1 +` and `1 / 0` to see that syntax and runtime errors occur
   at different stages.
2. Evaluate `let x = 10 in let f = \y -> x + y in let x = 99 in f 5`.
   The result is `15` because the closure saved its defining
   environment.
3. Compare `take 1 (map (\x -> 1 / (1 - x)) nats)` and the same
   expression with `take 2`. The first gets `[1]`; the second asks
   for the value that divides by zero. `sum nats` is rejected; sum a
   finite prefix instead.
