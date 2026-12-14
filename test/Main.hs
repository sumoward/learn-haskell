module Main (main) where

import Control.Applicative ((<|>))
import Control.Monad (forM_)
import Data.Char (isLower)
import Data.List (isPrefixOf)
import LearnHaskell.Eval (defaultEnv, eval, evalText)
import LearnHaskell.Expr
import LearnHaskell.ExprParser (parseExpr)
import LearnHaskell.Json
import LearnHaskell.Parser
import qualified LearnHaskell.Streams as Streams
import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)

type Test = (String, IO ())

main :: IO ()
main = do
  let tests = parserTests ++ expressionTests ++ evaluatorTests ++ streamTests ++ jsonTests
  forM_ tests $ \(name, check) -> do
    putStrLn ("  " ++ name)
    check
  putStrLn (show (length tests) ++ " tests passed")

equal :: (Eq a, Show a) => String -> a -> a -> Test
equal name want got = (name, if want == got then pure () else failTest message)
  where
    message = "expected " ++ show want ++ ", got " ++ show got

isLeft :: Show a => String -> Either err a -> Test
isLeft name outcome = (name, case outcome of
  Left _ -> pure ()
  Right value -> failTest ("expected a failure, got " ++ show value))

failTest :: String -> IO ()
failTest message = hPutStrLn stderr ("FAIL: " ++ message) >> exitFailure

parserTests :: [Test]
parserTests =
  [ equal "Functor, Applicative and Monad thread input" (Right "ab")
      (runParser (do
        first <- satisfy isLower <* char ':'
        (first :) <$> string "b" <* eof
        ) "a:b")
  , equal "Alternative retries only an unconsumed failure" (Right 'b')
      (runParser (char 'a' <|> char 'b') "b")
  , equal "a committed failure retains its location" (Left (ParseError 1 2 "expected 'a'"))
      (runParser ((char 'b' *> char 'a') <|> char 'b') "bc")
  , equal "explicit backtracking after consumption" (Right 'b')
      (runParser (tryParser (char 'b' *> char 'a') <|> char 'b') "bc")
  , equal "string is atomic; shared prefixes work" (Right "<")
      (runParser (choice [string "<=", string "<"] <* eof) "<")
  , equal "newline positions and labels" (Left (ParseError 2 1 "expected lowercase"))
      (runParser (string "a\n" *> (satisfy isLower <?> "lowercase")) "a\n3")
  , equal "symbol consumes trailing whitespace" (Right "x")
      (runParser (symbol "x" <* eof) "x \t\n")
  , equal "bracketed, comma-separated integers" (Right [-13, 2, 3])
      (runParser (between (symbol "[") (symbol "]") (sepBy1 integer (symbol ",")) <* eof)
        "[ -13, 2 , 3 ]")
  , equal "empty sepBy" (Right ([] :: [Integer])) (runParser (sepBy integer (char ',') <* eof) "")
  , isLeft "sepBy1 rejects empty input" (runParser (sepBy1 integer (char ',')) "")
  , isLeft "sepBy rejects trailing separators" (runParser (sepBy integer (char ',')) "1,")
  , equal "chainl1 is left associative" (Right 5)
      (runParser (chainl1 integer ((-) <$ symbol "-") <* eof) "10 - 3 - 2")
  , equal "number accepts fraction and exponent" (Right (-125))
      (runParser (number <* eof) "-1.25e+2")
  , isLeft "number rejects missing exponent digits" (runParser number "1e")
  , equal "Unicode identifier" (Right "_λ9") (runParser (identifier <* eof) "_λ9 ")
  , equal "string escapes" (Right "\"/\\\b\f\n\r\tλ")
      (runParser (stringLiteral <* eof) "\"\\\"\\/\\\\\\b\\f\\n\\r\\t\\u03bb\"")
  , isLeft "eof rejects trailing input" (runParser (char 'a' <* eof) "ab")
  ]

expressionTests :: [Test]
expressionTests =
  [ equal "application binds tighter than unary and arithmetic"
      (Right (EBin Add (EUnary Negate (EApp (EVar "f") (ENum 2)))
        (EBin Multiply (ENum 3) (ENum 4))))
      (parseExpr "-f 2 + 3 * 4")
  , equal "application is left associative" (Right (EApp (EApp (EVar "f") (ENum 1)) (ENum 2)))
      (parseExpr "f 1 2")
  , equal "keyword prefixes are identifiers"
      (Right (ELet "letter" (EVar "falsehood") (EVar "letter")))
      (parseExpr "let letter = falsehood in letter")
  , equal "conditional with list branches"
      (Right (EIf (EBool False) (EList []) (EList [EStr "ok"])))
      (parseExpr "if false then [] else [\"ok\"]")
  , isLeft "empty expression" (parseExpr "")
  , isLeft "reserved word is not a parameter" (parseExpr "\\if -> if")
  , isLeft "list cannot have a trailing comma" (parseExpr "[1,]")
  , isLeft "malformed application argument is not silently dropped" (parseExpr "f (1 + )")
  , isLeft "finite expression number overflow is rejected" (parseExpr "1e999")
  ]

evaluatorTests :: [Test]
evaluatorTests =
  [ result "operator precedence" "2 + 3 * 4" "14"
  , result "arithmetic left associativity" "10 - 3 - 2" "5"
  , result "division, negatives and floating remainder" "10 / 2 + -5.5 % 2" "3.5"
  , result "comparisons and boolean precedence" "2 <= 2 && 3 >= 2 || false" "true"
  , result "short-circuiting and unary not" "true || missing && !false" "true"
  , result "short-circuiting false and" "false && missing" "false"
  , result "only the selected branch is evaluated" "if !false then 1 else 1 / 0" "1"
  , result "closures capture the lexical environment"
      "let x = 4 in let f = \\y -> x + y in let x = 50 in f 3" "7"
  , result "curried closure" "(\\x -> \\y -> x * y) 6 7" "42"
  , result "equality on mixed nested lists" "[1, [false], \"x\"] == [1, [false], \"x\"]" "true"
  , result "inequality and string ordering" "\"a\" < \"b\" && 3 != 2 && 3 > 1" "true"
  , result "map, filter, sum and half-open range"
      "sum (map (\\x -> x * 2) (filter (\\x -> x >= 2) (range 0 5)))" "18"
  , result "head, tail and len" "head (tail [0, len [1, 2, 3]])" "3"
  , result "empty ranges and sum" "[range 3 3, range 3 1, sum [], len []]" "[[], [], 0, 0]"
  , result "empty input for map and filter" "[map (\\x -> x) [], filter (\\x -> true) []]" "[[], []]"
  , evalFailure "unbound variable" "missing" (UnboundVariable "missing")
  , evalFailure "boolean condition required" "if 0 then 1 else 2" (TypeMismatch "boolean" "number")
  , evalFailure "division by zero" "1 / 0" DivisionByZero
  , evalFailure "remainder by zero" "1 % 0" DivisionByZero
  , evalFailure "not callable" "1 2" (NotAFunction "number")
  , evalFailure "head on empty list" "head []" (InvalidArgument "head of an empty sequence")
  , evalFailure "tail on empty list" "tail []" (InvalidArgument "tail of an empty sequence")
  , evalFailure "fractional ranges are invalid" "range 0 1.5" (InvalidArgument "range expects a whole number")
  , evalFailure "negative take count" "take (-1) []" (InvalidArgument "take expects a nonnegative count")
  , evalFailure "list predicate must return a boolean" "filter (\\x -> 1) [true]"
      (TypeMismatch "boolean" "number")
  , equal "formatted parse diagnostic"
      (Left "parse error at 2:1: expected expression atom") (pretty <$> evalText "1 +\n")
  , equal "formatted evaluator diagnostic"
      (Left "evaluation error: division by zero") (pretty <$> evalText "1 / 0")
  ]

result :: String -> String -> String -> Test
result name source want = equal name (Right want) (pretty <$> evalText source)

evalFailure :: String -> String -> EvalError -> Test
evalFailure name source want = equal name (Right (Left want))
  (fmap (fmap pretty . eval defaultEnv) (parseExpr source))

streamTests :: [Test]
streamTests =
  [ equal "natural numbers" [0, 1, 2, 3, 4] (take 5 Streams.naturals)
  , equal "self-referential Fibonacci stream" [0, 1, 1, 2, 3, 5, 8, 13] (take 8 Streams.fibs)
  , equal "lazy sieve" [2, 3, 5, 7, 11, 13, 17] (take 7 Streams.primes)
  , equal "finite Collatz output" [6, 3, 10, 5, 16, 8, 4, 2, 1] (Streams.collatz 6)
  , equal "nonpositive Collatz input" [] (Streams.collatz 0)
  , equal "only the needed iterateStream step is forced" [1 :: Integer]
      (take 1 (Streams.iterateStream (const (error "forced the tail")) 1))
  , result "map composes with an infinite source" "take 4 (map (\\x -> x * x) nats)" "[0, 1, 4, 9]"
  , result "filter composes with an infinite source" "take 3 (filter (\\p -> p > 10) primes)" "[11, 13, 17]"
  , result "taking zero does not inspect the stream"
      "take 0 (filter (\\x -> 1 / x > 0) nats)" "[]"
  , result "taking one does not force the next mapped item"
      "take 1 (map (\\x -> 1 / (1 - x)) nats)" "[1]"
  , result "tail stays lazy" "take 3 (tail fibs)" "[1, 1, 2]"
  , result "the finite Fibonacci prefix does not force overflow" "len (take 1477 fibs)" "1477"
  , evalFailure "Fibonacci stream reports overflow when consumed"
      "take 1478 fibs" (InvalidArgument "numeric overflow in stream")
  , evalFailure "taking a failed mapped item surfaces its error"
      "take 2 (map (\\x -> 1 / (1 - x)) nats)" DivisionByZero
  , evalFailure "failing stream predicate surfaces its error"
      "head (filter (\\x -> x) nats)" (TypeMismatch "boolean" "number")
  , evalFailure "sum rejects streams instead of diverging" "sum nats"
      (TypeMismatch "list (use take for streams)" "stream")
  , evalFailure "len rejects streams instead of diverging" "len nats"
      (TypeMismatch "list (use take for streams)" "stream")
  ]

jsonTests :: [Test]
jsonTests =
  [ equal "nested JSON and null"
      (Right (JObject [("nested", JArray [JBool True, JNull, JObject []])]))
      (parseJson " \r\n{\"nested\": [true, null, {}]}\t")
  , equal "empty array and object reformat compactly" (Right "[\n  [],\n  {}\n]")
      (prettyJson <$> parseJson "[ [ ], { } ]")
  , equal "surrogate pairs decode into a single character" (Right (JString "🚀"))
      (parseJson "\"\\ud83d\\ude80\"")
  , equal "escaped unpaired surrogate round-trips"
      (Right (JString "\xd800\&a")) (parseJson "\"\\ud800\\u0061\"" >>= parseJson . prettyJson)
  , equal "nested JSON round-trips, including duplicate keys and large numbers"
      (parseJson detailedJson) (parseJson detailedJson >>= parseJson . prettyJson)
  , equal "JSON keeps numeric precision and exponent spelling"
      (Right (JArray (map JNumber ["9007199254740993", "-0", "1.25E-002", "1e999"])))
      (parseJson "[9007199254740993,-0,1.25E-002,1e999]")
  , equal "JSON error reports line and column"
      (Left (ParseError 2 8 "expected JSON value")) (parseJson "{\n  \"x\": }")
  , equal "malformed escape points at the escaped character" True
      (either (isPrefixOf "parse error at 1:3:" . pretty) (const False) (parseJson "\"\\q\""))
  ] ++ [isLeft ("reject invalid JSON: " ++ show source) (parseJson source) | source <-
    ["", "[1,]", "{\"x\":1,}", "01", "-01", "+1", "1.", ".1", "1e-", "true false",
     "null\x00a0", "\"raw\nnewline\"", "\"\\u00z0\"", "{\"x\" 1}"]]
  where
    detailedJson = "{\"x\": [false, {\"🚀\": \"\\u0000\\t\"}], \"x\": -55555555555555555}"
