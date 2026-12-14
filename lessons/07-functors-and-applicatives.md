# 7. Functors and applicatives

In GHCi (`cabal repl lib:learn-haskell`):

```haskell
import LearnHaskell.Parser
import Control.Applicative ((<|>))
runParser ((,) <$> integer <*> (symbol "," *> integer) <* eof) "12, 34"
runParser (string "<=" <|> string "<") "<"
```

The results are `Right (12,34)` and `Right "<"`. In
[`Parser.hs`](../src/LearnHaskell/Parser.hs), `fmap` (also spelled
`<$>`) transforms a parsed value without changing how much input was
consumed. `<*>` runs a parser for a function, then a parser for its
argument, and applies the function to that argument. Here `(,)` is a
curried constructor, and the two integer parsers are fixed in advance.
`*>` and `<*` keep only one of the results. `Alternative` adds an
empty failure and `<|>`, which tries its right parser if the left
failed without consuming anything. This project's `string` matches
atomically, so it works with overlapping tokens.

Mapping over a JavaScript array or promise, a Java `Optional`, a
Python iterable, or a Ruby enumerable is a familiar starting point.
Haskell's `Functor` abstracts the operation across different
constructors such as lists, `Either e`, and `Parser`. Its applicative
operators also compose several independent actions without manually
threading input or errors between them.

**Try it:** Change the first input to `"12,"` and check where the
second integer fails. Replace the second example's left parser with
`char '<' *> string "="`: why can't the parser try the other branch
after consuming `<`? Wrap that left branch in `tryParser` to compare.
