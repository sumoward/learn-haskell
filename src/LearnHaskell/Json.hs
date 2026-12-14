module LearnHaskell.Json (JsonValue (..), parseJson, prettyJson) where

import Control.Applicative (Alternative (..), optional)
import Data.Char (ord)
import Data.List (intercalate)
import LearnHaskell.Parser
import Numeric (showHex)

data JsonValue
  = JNull
  | JBool Bool
  | JNumber String
  | JString String
  | JArray [JsonValue]
  | JObject [(String, JsonValue)]
  deriving (Eq, Show)

parseJson :: String -> Either ParseError JsonValue
parseJson = runParser (whitespace *> value <* eof)

value :: Parser JsonValue
value = choice
  [ JNull <$ token "null"
  , JBool True <$ token "true"
  , JBool False <$ token "false"
  , JString <$> quoted
  , JNumber <$> tokenized jsonNumber
  , JArray <$> between (token "[") (token "]") (sepBy value (token ","))
  , JObject <$> between (token "{") (token "}") (sepBy member (token ","))
  ] <?> "JSON value"
  where
    member = (,) <$> quoted <*> (token ":" *> value)

quoted :: Parser String
quoted = tokenized stringLiteral

whitespace :: Parser ()
whitespace = () <$ many (satisfy (\c -> elem c " \n\r\t"))

tokenized :: Parser a -> Parser a
tokenized p = p <* whitespace

token :: String -> Parser String
token = tokenized . string

-- Keep the original spelling so even numbers outside Double's range round-trip.
jsonNumber :: Parser String
jsonNumber = do
  sign <- optional (char '-')
  whole <- ("0" <$ char '0') <|> ((:) <$> digitBetween '1' '9' <*> many digit)
  fraction <- optional ((:) <$> char '.' <*> some digit)
  exponentPart <- optional $ do
    marker <- satisfy (\c -> elem c "eE")
    prefix <- optional (satisfy (\c -> elem c "+-"))
    digits <- some digit
    pure (marker : maybe digits (: digits) prefix)
  pure (maybe whole (: whole) sign ++ maybe "" id fraction ++ maybe "" id exponentPart)
  where
    digit = digitBetween '0' '9' <?> "digit"
    digitBetween lo hi = satisfy (\c -> c >= lo && c <= hi)

prettyJson :: JsonValue -> String
prettyJson = render 0
  where
    render depth json = case json of
      JNull -> "null"
      JBool True -> "true"
      JBool False -> "false"
      JNumber literal -> literal
      JString content -> quote content
      JArray items -> block depth "[" "]" (map (render (depth + 1)) items)
      JObject members -> block depth "{" "}"
        [quote key ++ ": " ++ render (depth + 1) item | (key, item) <- members]
    block _ open close [] = open ++ close
    block depth open close rows = open ++ "\n"
      ++ intercalate ",\n" (map (indent (depth + 1) ++) rows)
      ++ "\n" ++ indent depth ++ close
    indent depth = replicate (depth * 2) ' '

quote :: String -> String
quote content = '"' : concatMap escape content ++ "\""
  where
    escape '"' = "\\\""
    escape '\\' = "\\\\"
    escape '\b' = "\\b"
    escape '\f' = "\\f"
    escape '\n' = "\\n"
    escape '\r' = "\\r"
    escape '\t' = "\\t"
    escape c
      | c < ' ' || (c >= '\xd800' && c <= '\xdfff') =
          let hex = showHex (ord c) ""
          in "\\u" ++ replicate (4 - length hex) '0' ++ hex
      | otherwise = [c]
