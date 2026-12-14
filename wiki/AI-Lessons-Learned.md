# AI Lessons Learned

## Compiler and test feedback were different tools

The first build stopped before type checking the parser: GHC reported
`cannot mix ‘$’ [infixr 0] and ‘<?>’ [infix 0] in the same infix expression`.
The agent had used two precedence-zero operators with incompatible
fixities in `identifier`. Passing the parenthesized parser directly
to `lexeme` made the grouping explicit.

The next build exposed `[-Wname-shadowing, Werror=name-shadowing]`:
`isLeft` in `test/Main.hs` took a parameter named `result`, also the
name of a top-level helper. Renaming the parameter to `outcome` fixed
the warning. `-Wall -Werror` made this easy to catch before running
tests; neither diagnostic required guessing at runtime behavior.

Once compilation succeeded, the 90-case test harness checked semantics:
precedence, closure capture, stream demand, and exact JSON round-trips.
The demo tested the CLI wiring. Compilation could catch an incorrectly
typed parser, but not whether subtraction associates correctly or
whether a formatter preserves a large JSON number.

## Zero third-party dependencies

Keeping the library, CLI, and test harness on `base` meant that
building and testing did not have to download third-party packages
from Hackage. This removed a source of dependency-resolution and
network flakiness and kept the local feedback loop short. A fresh
Cabal installation can still initialize its Hackage index, and CI
still needs to obtain the toolchain.

## The VM shell affected the installer

GHCup reported `Process "gmake" with arguments ["install"] failed with exit code 2.`
The install log stopped at a comment-only recipe. On this VM, a
comment-only `bash -c` returned status 1 with the injected `BASH_ENV`
and 0 without it. After installing the required `libncurses5` and
`libtinfo5` packages and unsetting `BASH_ENV` for the bootstrap
process, GHCup successfully installed the pinned versions. Test
the actual shell behavior before assuming an installer failure is a
missing download or a broken compiler.

## Lazy streams need a way to report delayed errors

Walking the whole list with an eager error check would make infinite
inputs unusable. `VStream` keeps a lazy list; stream `map` and
`filter` defer a failed element with `VStreamError`. Consumers turn
it back into an `EvalError` when they reach it. Tests for
`take 0`, `take 1`, and `take 2` distinguish a genuinely lazy
implementation from one that merely happens to work on short lists.

## CI and Devin Review

On the first PR commit, the Ubuntu build, test suite, and demo passed.
The macOS check was still running when the overflow regression was
reproduced. The original tests exercised short stream prefixes, which
were all finite, so a passing suite did not rule out long-prefix bugs.

Devin Review found that `take 1478 fibs` printed `Infinity` as a
successful result. The source Fibonacci stream uses exact `Integer`
values, but the interpreter converts each element to `Double`.
GHC accepts that conversion because the types are correct; a value
outside the finite range can still overflow at runtime.

The fix validates each conversion when the element is demanded and
uses the existing deferred stream error to report
`numeric overflow in stream`. Two regression tests cover the boundary:
the first 1,477 elements remain usable, but asking for the next one
returns the overflow error. Checks for subsequent commits are on
[PR #1](https://github.com/sumoward/learn-haskell/pull/1/checks).
