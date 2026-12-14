module LearnHaskell.Streams (naturals, fibs, primes, collatz, iterateStream) where

naturals :: [Integer]
naturals = iterateStream (+ 1) 0

fibs :: [Integer]
fibs = 0 : 1 : zipWith (+) fibs (drop 1 fibs)

primes :: [Integer]
primes = sieve (iterateStream (+ 1) 2)
  where
    sieve [] = []
    sieve (p : rest) = p : sieve (filter (\n -> rem n p /= 0) rest)

collatz :: Integer -> [Integer]
collatz n
  | n < 1 = []
  | n == 1 = [1]
  | even n = n : collatz (n `quot` 2)
  | otherwise = n : collatz (3 * n + 1)

iterateStream :: (a -> a) -> a -> [a]
iterateStream step initial = initial : iterateStream step (step initial)
