module LearnHaskell.Eval (defaultEnv, eval, evalText) where

import Control.Monad (foldM, (>=>))
import Data.Bifunctor (first)
import Data.List (foldl')
import LearnHaskell.Expr
import LearnHaskell.ExprParser (parseExpr)
import qualified LearnHaskell.Streams as Streams

defaultEnv :: Env
defaultEnv =
  [ ("nats", numericStream Streams.naturals)
  , ("fibs", numericStream Streams.fibs)
  , ("primes", numericStream Streams.primes)
  , binaryBuiltin "take" takeValues
  , binaryBuiltin "map" (transform "map" mapValues)
  , binaryBuiltin "filter" (transform "filter" filterValues)
  , unaryBuiltin "sum" (finiteList >=> sumValues)
  , unaryBuiltin "len" (fmap (VNum . fromInteger . foldl' (\n _ -> n + 1) 0) . finiteList)
  , unaryBuiltin "head" headValue
  , unaryBuiltin "tail" tailValue
  , binaryBuiltin "range" rangeValues
  ]
  where
    numericStream = VStream . map (either VStreamError id . numericValue)
    numericValue n
      | isInfinite value || isNaN value = Left (InvalidArgument "numeric overflow in stream")
      | otherwise = Right (VNum value)
      where
        value = fromInteger n
    unaryBuiltin name f = (name, VBuiltin name f)
    binaryBuiltin name f = unaryBuiltin name $ \x -> Right (VBuiltin name (f x))
    sumValues xs = VNum <$> foldM (\acc value -> num value >>= finiteResult . (+ acc)) 0 xs

evalText :: String -> Either String Value
evalText input = do
  expr <- first pretty (parseExpr input)
  first pretty (eval defaultEnv expr)

eval :: Env -> Expr -> Either EvalError Value
eval env expr = case expr of
  ENum n -> VNum <$> finiteResult n
  EBool b -> Right (VBool b)
  EStr s -> Right (VStr s)
  EVar name -> maybe (Left (UnboundVariable name)) Right (lookup name env)
  EList items -> VList <$> traverse (eval env) items
  EUnary Negate item -> VNum . negate <$> (eval env item >>= num)
  EUnary Not item -> VBool . not <$> (eval env item >>= boolean)
  EBin And left right -> do
    x <- eval env left >>= boolean
    if x then VBool <$> (eval env right >>= boolean) else Right (VBool False)
  EBin Or left right -> do
    x <- eval env left >>= boolean
    if x then Right (VBool True) else VBool <$> (eval env right >>= boolean)
  EBin op left right -> eval env left >>= \l -> eval env right >>= binary op l
  EIf cond yes no -> do
    chooseYes <- eval env cond >>= boolean
    eval env (if chooseYes then yes else no)
  ELet name value body -> do
    bound <- eval env value
    eval ((name, bound) : env) body
  ELam name body -> Right (VClosure name body env)
  EApp f arg -> do
    function <- eval env f
    callable <- asFunction function
    eval env arg >>= callable

asFunction :: Value -> Either EvalError (Value -> Either EvalError Value)
asFunction (VClosure name body env) = Right (\arg -> eval ((name, arg) : env) body)
asFunction (VBuiltin _ f) = Right f
asFunction value = Left (NotAFunction (valueType value))

binary :: BinOp -> Value -> Value -> Either EvalError Value
binary op l r = case op of
  Add -> arithmetic (\x y -> finiteResult (x + y))
  Subtract -> arithmetic (\x y -> finiteResult (x - y))
  Multiply -> arithmetic (\x y -> finiteResult (x * y))
  Divide -> arithmetic (nonzero (\x y -> finiteResult (x / y)))
  Modulo -> arithmetic (nonzero modulo)
  Equal -> VBool <$> equalValues l r
  NotEqual -> VBool . not <$> equalValues l r
  Less -> order (== LT)
  LessEqual -> order (/= GT)
  Greater -> order (== GT)
  GreaterEqual -> order (/= LT)
  And -> VBool <$> ((&&) <$> boolean l <*> boolean r)
  Or -> VBool <$> ((||) <$> boolean l <*> boolean r)
  where
    arithmetic f = do
      x <- num l
      y <- num r
      VNum <$> f x y
    nonzero f x y
      | y == 0 = Left DivisionByZero
      | otherwise = f x y
    modulo x y =
      let a = toRational x
          b = toRational y
          quotient = truncate (a / b) :: Integer
      in finiteResult (fromRational (a - fromInteger quotient * b))
    order predicate = VBool . predicate <$> case (l, r) of
      (VStr x, VStr y) -> Right (compare x y)
      _ -> compare <$> num l <*> num r

equalValues :: Value -> Value -> Either EvalError Bool
equalValues l r = case (l, r) of
  (VNum x, VNum y) -> Right (x == y)
  (VBool x, VBool y) -> Right (x == y)
  (VStr x, VStr y) -> Right (x == y)
  (VList xs, VList ys) -> equalLists xs ys
  _ | not (comparable l && comparable r) ->
        Left (InvalidArgument "functions and streams cannot be compared for equality")
    | otherwise -> Right False
  where
    equalLists [] [] = Right True
    equalLists (x : xs) (y : ys) = do
      equal <- equalValues x y
      if equal then equalLists xs ys else Right False
    equalLists _ _ = Right False
    comparable (VClosure _ _ _) = False
    comparable (VBuiltin _ _) = False
    comparable (VStream _) = False
    comparable (VStreamError _) = False
    comparable _ = True

valueType :: Value -> String
valueType value = case value of
  VNum _ -> "number"
  VBool _ -> "boolean"
  VStr _ -> "string"
  VList _ -> "list"
  VStream _ -> "stream"
  VClosure _ _ _ -> "function"
  VBuiltin _ _ -> "function"
  VStreamError _ -> "stream error"

expectedType :: String -> Value -> Either EvalError a
expectedType expected value = Left (TypeMismatch expected (valueType value))

num :: Value -> Either EvalError Double
num (VNum n) = finiteResult n
num value = expectedType "number" value

boolean :: Value -> Either EvalError Bool
boolean (VBool b) = Right b
boolean value = expectedType "boolean" value

finiteResult :: Double -> Either EvalError Double
finiteResult n
  | isInfinite n || isNaN n = Left (InvalidArgument "number is outside the finite Double range")
  | otherwise = Right n

wholeNumber :: String -> Value -> Either EvalError Integer
wholeNumber context value = do
  n <- num value
  let whole = truncate n
  if fromInteger whole == n then Right whole
    else Left (InvalidArgument (context ++ " expects a whole number"))

finiteList :: Value -> Either EvalError [Value]
finiteList (VList xs) = Right xs
finiteList value = expectedType "list (use take for streams)" value

sequenceParts :: Value -> Either EvalError (Bool, [Value])
sequenceParts (VList xs) = Right (False, xs)
sequenceParts (VStream xs) = Right (True, xs)
sequenceParts value = expectedType "list or stream" value

streamItem :: Value -> Either EvalError Value
streamItem (VStreamError err) = Left err
streamItem value = Right value

takeValues :: Value -> Value -> Either EvalError Value
takeValues amount items = do
  n <- wholeNumber "take" amount
  if n < 0 then Left (InvalidArgument "take expects a nonnegative count") else do
    (_, xs) <- sequenceParts items
    VList <$> prefix n xs
  where
    prefix 0 _ = Right []
    prefix _ [] = Right []
    prefix n (x : xs) = (:) <$> streamItem x <*> prefix (n - 1) xs

headValue :: Value -> Either EvalError Value
headValue items = do
  (_, xs) <- sequenceParts items
  case xs of
    [] -> Left (InvalidArgument "head of an empty sequence")
    x : _ -> streamItem x

tailValue :: Value -> Either EvalError Value
tailValue items = do
  (isStream, xs) <- sequenceParts items
  case xs of
    [] -> Left (InvalidArgument "tail of an empty sequence")
    x : rest -> (if isStream then VStream else VList) rest <$ streamItem x

rangeValues :: Value -> Value -> Either EvalError Value
rangeValues start stop = do
  lo <- wholeNumber "range" start
  hi <- wholeNumber "range" stop
  Right (VList (map (VNum . fromInteger) [lo .. hi - 1]))

transform
  :: String
  -> ((Value -> Either EvalError Value) -> Value -> Either EvalError (Maybe Value))
  -> Value -> Value -> Either EvalError Value
transform name step function items = do
  callable <- case asFunction function of
    Left _ -> expectedType ("function for " ++ name) function
    result -> result
  (isStream, xs) <- sequenceParts items
  let results = transformItems (step callable) xs
  if isStream then Right (VStream (map (either VStreamError id) results))
    else VList <$> sequenceA results

transformItems :: (Value -> Either EvalError (Maybe Value)) -> [Value] -> [Either EvalError Value]
transformItems _ [] = []
transformItems step (x : xs) = case streamItem x >>= step of
  Left err -> [Left err]
  Right Nothing -> transformItems step xs
  Right (Just item) -> Right item : transformItems step xs

mapValues :: (Value -> Either EvalError Value) -> Value -> Either EvalError (Maybe Value)
mapValues f x = Just <$> f x

filterValues :: (Value -> Either EvalError Value) -> Value -> Either EvalError (Maybe Value)
filterValues f x = do
  keep <- f x >>= boolean
  Right (if keep then Just x else Nothing)
