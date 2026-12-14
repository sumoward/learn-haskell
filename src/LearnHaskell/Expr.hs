module LearnHaskell.Expr
  ( Expr (..), UnaryOp (..), BinOp (..), Value (..), Env, EvalError (..)
  , Pretty (..)
  ) where

import Data.List (intercalate)
import LearnHaskell.Parser (ParseError (..))

data Expr
  = ENum Double
  | EBool Bool
  | EStr String
  | EVar String
  | EList [Expr]
  | EUnary UnaryOp Expr
  | EBin BinOp Expr Expr
  | EIf Expr Expr Expr
  | ELet String Expr Expr
  | ELam String Expr
  | EApp Expr Expr
  deriving (Eq, Show)

data UnaryOp = Negate | Not
  deriving (Eq, Show)

data BinOp
  = Add | Subtract | Multiply | Divide | Modulo
  | Equal | NotEqual | Less | LessEqual | Greater | GreaterEqual
  | And | Or
  deriving (Eq, Show)

type Env = [(String, Value)]

data Value
  = VNum Double
  | VBool Bool
  | VStr String
  | VList [Value]
  | VStream [Value]
  | VClosure String Expr Env
  | VBuiltin String (Value -> Either EvalError Value)
  | VStreamError EvalError

data EvalError
  = UnboundVariable String
  | TypeMismatch String String
  | DivisionByZero
  | NotAFunction String
  | InvalidArgument String
  deriving (Eq, Show)

class Pretty a where
  pretty :: a -> String

instance Pretty Expr where
  pretty expr = case expr of
    ENum n -> prettyNumber n
    EBool b -> prettyBool b
    EStr s -> show s
    EVar name -> name
    EList items -> prettyList items
    EUnary op e -> "(" ++ unaryText op ++ pretty e ++ ")"
    EBin op l r -> "(" ++ pretty l ++ " " ++ binText op ++ " " ++ pretty r ++ ")"
    EIf c t e -> "(if " ++ pretty c ++ " then " ++ pretty t ++ " else " ++ pretty e ++ ")"
    ELet name value body -> "(let " ++ name ++ " = " ++ pretty value ++ " in " ++ pretty body ++ ")"
    ELam name body -> "(\\" ++ name ++ " -> " ++ pretty body ++ ")"
    EApp f x -> "(" ++ pretty f ++ " " ++ pretty x ++ ")"

instance Pretty Value where
  pretty value = case value of
    VNum n -> prettyNumber n
    VBool b -> prettyBool b
    VStr s -> show s
    VList items -> prettyList items
    VStream _ -> "<stream; use take to inspect it>"
    VClosure param _ _ -> "<closure " ++ param ++ ">"
    VBuiltin name _ -> "<builtin " ++ name ++ ">"
    VStreamError err -> "<" ++ pretty err ++ ">"

instance Pretty EvalError where
  pretty err = "evaluation error: " ++ case err of
    UnboundVariable name -> "unbound variable " ++ show name
    TypeMismatch expected actual -> "expected " ++ expected ++ ", got " ++ actual
    DivisionByZero -> "division by zero"
    NotAFunction actual -> "not a function: " ++ actual
    InvalidArgument message -> message

instance Pretty ParseError where
  pretty err = "parse error at " ++ show (errorLine err) ++ ":" ++ show (errorColumn err)
    ++ ": " ++ errorMessage err

prettyNumber :: Double -> String
prettyNumber n
  | isNaN n || isInfinite n || isNegativeZero n = show n
  | abs n < 1e16 && n == fromInteger whole = show whole
  | otherwise = show n
  where
    whole = truncate n

prettyBool :: Bool -> String
prettyBool True = "true"
prettyBool False = "false"

prettyList :: Pretty a => [a] -> String
prettyList items = "[" ++ intercalate ", " (map pretty items) ++ "]"

unaryText :: UnaryOp -> String
unaryText Negate = "-"
unaryText Not = "!"

binText :: BinOp -> String
binText op = case op of
  Add -> "+"
  Subtract -> "-"
  Multiply -> "*"
  Divide -> "/"
  Modulo -> "%"
  Equal -> "=="
  NotEqual -> "!="
  Less -> "<"
  LessEqual -> "<="
  Greater -> ">"
  GreaterEqual -> ">="
  And -> "&&"
  Or -> "||"
