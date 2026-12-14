# Setup and Build

Install GHC 9.6.7 or later and Cabal 3.10 or later. [GHCup](https://www.haskell.org/ghcup/)
can install both. To match the CI versions after installing GHCup:

```sh
ghcup install ghc 9.6.7
ghcup set ghc 9.6.7
ghcup install cabal 3.10.3.0
ghcup set cabal 3.10.3.0
ghc --version
cabal --version
```

If the shell cannot find the tools, load the environment supplied by
GHCup; for Bash, use `source "$HOME/.ghcup/env"`.

```sh
git clone https://github.com/sumoward/learn-haskell.git
cd learn-haskell
cabal build all --enable-tests
cabal test all --test-show-details=direct
cabal run learn-haskell -- --demo
cabal run learn-haskell -- --eval "$(cat examples/demo.expr)"
cabal run learn-haskell -- --json "$(cat examples/sample.json)"
```

The library, test harness, and executable use only the compiler's
`base` package. A fresh Cabal setup may still contact Hackage to
initialize its index; this project doesn't need packages fetched
from that index.

## Two interactive consoles

- `cabal run learn-haskell -- --repl` runs the showcase language.
  Try `:help`, `:ast 2 + 3 * 4`, `:json {"day":4}`, `:env`,
  `take 5 primes`, and `:quit`.
- `cabal repl lib:learn-haskell` starts GHCi for Haskell itself.
  Try `import LearnHaskell.Streams`, `:type fibs`, and `take 5 fibs`.
