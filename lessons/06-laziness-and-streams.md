# 6. Laziness and streams

In the showcase REPL, try:

```text
take 8 fibs
take 5 (filter (\p -> p > 10) primes)
take 4 (map (\x -> x * x) nats)
```

Open [`Streams.hs`](../src/LearnHaskell/Streams.hs). The list `fibs`
starts with `0` and `1`; its tail uses `zipWith (+)` on the same
list and that list shifted by one. The first two elements are enough
to compute the third. `primes` emits the first candidate and uses
`filter` to remove its multiples from the remaining candidates.

Haskell is *non-strict*: a function need not evaluate an argument it
doesn't use. GHC can represent a suspended computation as a *thunk*;
when needed, its result can be shared. JavaScript and Python generators,
Java streams, and Ruby `Enumerator::Lazy` express demand explicitly.
In Haskell these producers return ordinary lists, and ordinary list
functions can work on a finite prefix of an infinite producer.

In [`Eval.hs`](../src/LearnHaskell/Eval.hs), `VStream` preserves a
lazy list. A mapped or filtered item that fails becomes a deferred
`VStreamError`; `take`, `head`, or `tail` reports that error if it
reaches the item. The pretty-printer doesn't read a stream, and `sum`
and `len` require a list. Laziness doesn't guarantee progress: asking
for the first match from an infinite stream filtered by a predicate
that is always false still never finishes.

**Try it:** Compare `take 1 (map (\x -> 1 / (1 - x)) nats)` with
`take 2 (map (\x -> 1 / (1 - x)) nats)`. Why does only the second
demand the failing value?
