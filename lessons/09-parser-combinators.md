# 9. Parser combinators from scratch

In the showcase REPL, compare `:ast 10 - 3 - 2`, `:ast 2 + 3 * 4`,
and `:json [1,]`. The subtraction groups left, multiplication binds
more tightly than addition, and the final comma requires a value.

Trace the three layers:

1. [`Parser.hs`](../src/LearnHaskell/Parser.hs): a `Parser a` wraps
   a function from remaining input and position to a result.
   `satisfy` consumes one matching character, `lexeme` consumes
   trailing whitespace, and `sepBy` builds a possibly empty list.
   Failure after a consumed separator is not an empty-list match.
2. [`ExprParser.hs`](../src/LearnHaskell/ExprParser.hs): start at
   `expression` and follow the precedence calls down to `atom`.
   `chainl1` accumulates a left-associated tree for each binary
   precedence level. `application` folds successive atoms into
   nested `EApp` nodes.
3. [`Json.hs`](../src/LearnHaskell/Json.hs): `value` combines
   alternatives for JSON values, `between` handles delimiters, and
   `sepBy` handles commas. JSON admits only its four whitespace
   characters and has stricter numbers than the expression grammar.
   Both entry points check `eof` to reject trailing junk.

JavaScript's `JSON.parse`, Python's `json.loads`, and Ruby's
`JSON.parse` hide the grammar; Java projects often rely on a
library like Jackson. All four could build this combinator library.
Here the output type `Parser a` travels with each rule, so
combining parsers and constructing the typed tree are the same task.

**Try it:** Compare `:json {"ok":true}` with `:json {"ok":true,}`.
Find the point where `sepBy` commits to another member. Then compare
`:json 01` with expression input `01` and explain the difference.
