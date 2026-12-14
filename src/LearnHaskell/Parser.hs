module LearnHaskell.Parser
  ( ParseError (..)
  , Parser
  , runParser
  , satisfy, char, string, eof, failure
  , spaces, lexeme, symbol, between, sepBy, sepBy1, chainl1
  , integer, number, unsignedNumber, stringLiteral, identifier
  , choice, tryParser, label, (<?>)
  ) where

import Control.Applicative (Alternative (..), optional)
import Data.Char (chr, digitToInt, isAlpha, isAlphaNum, isHexDigit, isSpace)
import Data.List (foldl', stripPrefix)
import Text.Read (readMaybe)

data ParseError = ParseError
  { errorLine :: Int
  , errorColumn :: Int
  , errorMessage :: String
  } deriving (Eq, Show)

data Input = Input String !Int !Int !Int

data Result a = Parsed a Input | Failed !Int ParseError

newtype Parser a = Parser (Input -> Result a)

instance Functor Parser where
  fmap f (Parser p) = Parser $ \input -> case p input of
    Parsed a rest -> Parsed (f a) rest
    Failed offset err -> Failed offset err

instance Applicative Parser where
  pure a = Parser (Parsed a)
  pf <*> pa = do
    f <- pf
    a <- pa
    pure (f a)

instance Monad Parser where
  Parser p >>= f = Parser $ \input -> case p input of
    Parsed a rest -> let Parser next = f a in next rest
    Failed offset err -> Failed offset err

instance Alternative Parser where
  empty = failure "no alternative matched"
  Parser p <|> Parser q = Parser $ \input@(Input _ _ _ start) ->
    case p input of
      Failed offset _ | offset == start -> q input
      result -> result

runParser :: Parser a -> String -> Either ParseError a
runParser (Parser p) source = case p (Input source 1 1 0) of
  Parsed a _ -> Right a
  Failed _ err -> Left err

advance :: Char -> Input -> Input
advance c (Input source line column offset)
  | c == '\n' = Input source (line + 1) 1 (offset + 1)
  | otherwise = Input source line (column + 1) (offset + 1)

reject :: String -> Input -> Result a
reject message (Input _ line column offset) =
  Failed offset (ParseError line column message)

failure :: String -> Parser a
failure message = Parser (reject message)

satisfy :: (Char -> Bool) -> Parser Char
satisfy predicate = Parser $ \input@(Input source line column offset) ->
  case source of
    c : rest | predicate c -> Parsed c (advance c (Input rest line column offset))
    c : _ -> reject ("unexpected " ++ show c) input
    [] -> reject "unexpected end of input" input

char :: Char -> Parser Char
char c = satisfy (== c) <?> show c

string :: String -> Parser String
string literal = Parser $ \input@(Input source line column offset) ->
  case stripPrefix literal source of
    Just rest -> Parsed literal (foldl' (flip advance) (Input rest line column offset) literal)
    Nothing -> reject ("expected " ++ show literal) input

eof :: Parser ()
eof = Parser $ \input@(Input source _ _ _) -> case source of
  [] -> Parsed () input
  _ -> reject "expected end of input" input

spaces :: Parser ()
spaces = () <$ many (satisfy isSpace)

lexeme :: Parser a -> Parser a
lexeme parser = parser <* spaces

symbol :: String -> Parser String
symbol = lexeme . string

between :: Parser open -> Parser close -> Parser a -> Parser a
between open close parser = open *> parser <* close

sepBy1 :: Parser a -> Parser sep -> Parser [a]
sepBy1 parser sep = (:) <$> parser <*> many (sep *> parser)

sepBy :: Parser a -> Parser sep -> Parser [a]
sepBy parser sep = sepBy1 parser sep <|> pure []

chainl1 :: Parser a -> Parser (a -> a -> a) -> Parser a
chainl1 term operator = term >>= rest
  where
    rest left = (do
      combine <- operator
      right <- term
      rest (combine left right)) <|> pure left

asciiDigit :: Parser Char
asciiDigit = satisfy (\c -> c >= '0' && c <= '9') <?> "digit"

sign :: Parser String
sign = maybe "" (: []) <$> optional (char '-')

integer :: Parser Integer
integer = lexeme (read <$> ((++) <$> sign <*> some asciiDigit))

number :: Parser Double
number = do
  prefix <- sign
  value <- unsignedNumber
  pure (if null prefix then value else negate value)

unsignedNumber :: Parser Double
unsignedNumber = lexeme $ do
  whole <- some asciiDigit <?> "number"
  fraction <- optional ((:) <$> char '.' <*> some asciiDigit)
  exponentPart <- optional $ do
    marker <- satisfy (\c -> elem c "eE")
    exponentSign <- optional (satisfy (\c -> elem c "+-"))
    digits <- some asciiDigit
    pure (marker : maybe digits (: digits) exponentSign)
  case readMaybe (whole ++ maybe "" id fraction ++ maybe "" id exponentPart) of
    Just value | not (isInfinite value || isNaN value) -> pure value
    _ -> failure "number is outside the finite Double range"

stringLiteral :: Parser String
stringLiteral = between (char '"') (char '"') (many character)
  where
    character = (char '\\' *> escape)
      <|> satisfy (\c -> c >= ' ' && c /= '"' && c /= '\\' && not (isSurrogate c))
    escape = choice
      [ '"' <$ char '"', '\\' <$ char '\\', '/' <$ char '/'
      , '\b' <$ char 'b', '\f' <$ char 'f', '\n' <$ char 'n'
      , '\r' <$ char 'r', '\t' <$ char 't', char 'u' *> unicode
      ] <?> "string escape"
    unicode = do
      first <- hexCode
      if first >= 0xd800 && first <= 0xdbff
        then do
          second <- optional . tryParser $ do
            _ <- string "\\u"
            low <- hexCode
            if low >= 0xdc00 && low <= 0xdfff
              then pure low
              else failure "expected a low surrogate"
          pure $ case second of
            Just low -> chr (0x10000 + (first - 0xd800) * 0x400 + low - 0xdc00)
            Nothing -> chr first
        else pure (chr first)
    hexCode = foldl' (\n c -> n * 16 + digitToInt c) 0
      <$> sequenceA (replicate 4 (satisfy isHexDigit <?> "hex digit"))
    isSurrogate c = c >= '\xd800' && c <= '\xdfff'

identifier :: Parser String
identifier = lexeme
  ((:) <$> satisfy (\c -> isAlpha c || c == '_')
       <*> many (satisfy (\c -> isAlphaNum c || c == '_'))) <?> "identifier"

choice :: [Parser a] -> Parser a
choice [] = empty
choice (parser : parsers) = foldl' (<|>) parser parsers

tryParser :: Parser a -> Parser a
tryParser (Parser parser) = Parser $ \input@(Input _ _ _ offset) ->
  case parser input of
    Failed _ err -> Failed offset err
    result -> result

label :: String -> Parser a -> Parser a
label expected (Parser parser) = Parser $ \input@(Input _ line column start) ->
  case parser input of
    Failed offset err
      | offset == start && errorLine err == line && errorColumn err == column ->
          Failed offset (err {errorMessage = "expected " ++ expected})
    result -> result

infix 0 <?>
(<?>) :: Parser a -> String -> Parser a
(<?>) = flip label
