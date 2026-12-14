module Main (main) where

import Data.Char (isSpace)
import Data.List (intercalate)
import LearnHaskell.Eval (defaultEnv, evalText)
import LearnHaskell.Expr (Pretty (pretty))
import LearnHaskell.ExprParser (parseExpr)
import LearnHaskell.Json (parseJson, prettyJson)
import System.Environment (getArgs)
import System.Exit (exitFailure)
import System.IO (hFlush, hPutStrLn, isEOF, stderr, stdout)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [] -> repl
    ["--repl"] -> repl
    ["--demo"] -> demo
    ["--eval", source] -> printCommand (evaluate source)
    ["--json", source] -> printCommand (formatJson source)
    _ -> hPutStrLn stderr usage >> exitFailure

usage :: String
usage = "Usage: learn-haskell [--repl | --demo | --eval EXPR | --json JSON]"

evaluate :: String -> Either String String
evaluate = fmap pretty . evalText

formatJson :: String -> Either String String
formatJson = either (Left . pretty) (Right . prettyJson) . parseJson

printCommand :: Either String String -> IO ()
printCommand = either (\err -> hPutStrLn stderr err >> exitFailure) putStrLn

printResult :: Either String String -> IO ()
printResult = either putStrLn putStrLn

help :: String
help = unlines
  [ ":help       show this help"
  , ":ast EXPR   show the parsed abstract syntax tree"
  , ":json JSON  parse and indent JSON"
  , ":env        list built-in names"
  , ":quit       exit the REPL"
  ]

repl :: IO ()
repl = do
  putStrLn "Learn Haskell REPL. Enter an expression or :help."
  loop
  where
    loop = do
      putStr "haskell> "
      hFlush stdout
      atEnd <- isEOF
      if atEnd then putStrLn "" else do
        input <- dropWhile isSpace <$> getLine
        case break isSpace input of
          ("", _) -> loop
          (":quit", args) | all isSpace args -> pure ()
          (":help", args) | all isSpace args -> putStr help >> loop
          (":env", args) | all isSpace args -> putStrLn (intercalate ", " (map fst defaultEnv)) >> loop
          (":ast", args) -> printResult (either (Left . pretty) (Right . show) (parseExpr args)) >> loop
          (":json", args) -> printResult (formatJson args) >> loop
          (':' : command, _) -> putStrLn ("Unknown command: :" ++ command ++ " (try :help)") >> loop
          _ -> printResult (evaluate input) >> loop

demo :: IO ()
demo = do
  putStrLn "Day 4: parsing, evaluation, and laziness"
  mapM_ (example printCommand)
    [ "2 + 3 * 4"
    , "if 3 <= 3 && !false then \"Haskell\" else \"unreachable\""
    , "let offset = 10 in let add = \\x -> x + offset in let offset = 100 in add 5"
    , "take 8 fibs"
    , "take 5 (map (\\x -> x * x) nats)"
    , "sum (take 5 (filter (\\p -> p > 10) primes))"
    ]
  putStrLn "\nJSON:"
  printCommand (formatJson "{\"language\":\"Haskell\",\"day\":4,\"topics\":[\"types\",\"\\u03bb\"],\"lazy\":true}")
  putStrLn "\nErrors are values too:"
  mapM_ (example printResult) ["1 +", "1 / 0", "notDefined"]
  where
    example display source = putStrLn ("\n> " ++ source) >> display (evaluate source)
