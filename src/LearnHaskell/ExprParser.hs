module LearnHaskell.ExprParser (parseExpr) where

import Control.Applicative (Alternative (..))
import Data.List (foldl')
import LearnHaskell.Expr
import LearnHaskell.Parser

parseExpr :: String -> Either ParseError Expr
parseExpr = runParser (spaces *> expression <* eof)

expression :: Parser Expr
expression = choice [letExpr, ifExpr, lambda, disjunction] <?> "expression"
  where
    letExpr = ELet <$> (keyword "let" *> name) <*> (symbol "=" *> expression)
                  <*> (keyword "in" *> expression)
    ifExpr = EIf <$> (keyword "if" *> expression) <*> (keyword "then" *> expression)
                 <*> (keyword "else" *> expression)
    lambda = ELam <$> (symbol "\\" *> name) <*> (symbol "->" *> expression)

disjunction :: Parser Expr
disjunction = binary conjunction [("||", Or)]

conjunction :: Parser Expr
conjunction = binary comparison [("&&", And)]

comparison :: Parser Expr
comparison = binary addition
  [("==", Equal), ("!=", NotEqual), ("<=", LessEqual), (">=", GreaterEqual),
   ("<", Less), (">", Greater)]

addition :: Parser Expr
addition = binary multiplication [("+", Add), ("-", Subtract)]

multiplication :: Parser Expr
multiplication = binary unary [("*", Multiply), ("/", Divide), ("%", Modulo)]

binary :: Parser Expr -> [(String, BinOp)] -> Parser Expr
binary term ops = chainl1 term (choice [EBin op <$ symbol token | (token, op) <- ops])

unary :: Parser Expr
unary = (EUnary Negate <$> (symbol "-" *> unary))
    <|> (EUnary Not <$> (symbol "!" *> unary))
    <|> application

application :: Parser Expr
application = foldl' EApp <$> atom <*> many atom

atom :: Parser Expr
atom = choice
  [ ENum <$> unsignedNumber
  , EBool True <$ keyword "true"
  , EBool False <$ keyword "false"
  , EStr <$> lexeme stringLiteral
  , EList <$> between (symbol "[") (symbol "]") (sepBy expression (symbol ","))
  , between (symbol "(") (symbol ")") expression
  , EVar <$> name
  ] <?> "expression atom"

keyword :: String -> Parser ()
keyword expected = tryParser $ do
  actual <- identifier
  if actual == expected then pure () else failure ("expected " ++ show expected)

name :: Parser String
name = tryParser $ do
  candidate <- identifier
  if elem candidate ["let", "in", "if", "then", "else", "true", "false"]
    then failure ("reserved word " ++ show candidate)
    else pure candidate
