-- PropertyTests.hs
-- Property-based tests using the real QuickCheck library.
-- Run with: runghc PropertyTests.hs

module Main where

import Data.Ratio            (Rational, (%))
import Test.QuickCheck


-- ─────────────────────────────────────────────
-- The functions under test
-- ─────────────────────────────────────────────

type Money = Rational

data Transaction
    = Credit String Money
    | Debit  String Money

data Account = Account
    { owner        :: String
    , transactions :: [Transaction]
    }

transactionValue :: Transaction -> Money
transactionValue (Credit _ amount) =  amount
transactionValue (Debit  _ amount) = -amount

balance :: Account -> Money
balance acc = foldr (+) 0 (map transactionValue (transactions acc))

applyInterest :: Rational -> Account -> Money
applyInterest rate acc = balance acc * (1 + rate)

isOverdrawn :: Account -> Bool
isOverdrawn acc = balance acc < 0

applyDiscount :: Rational -> Rational -> Rational
applyDiscount rate price = price * (1 - rate)


-- ─────────────────────────────────────────────
-- Custom generators
--
-- QuickCheck uses the Arbitrary type class to generate random values.
-- We teach it how to generate valid rates (0–1) and positive Money amounts.
-- ─────────────────────────────────────────────

-- A valid discount/interest rate: between 0 and 1
newtype Rate = Rate Rational deriving (Show)

instance Arbitrary Rate where
    arbitrary = do
        n <- chooseInteger (0, 100)   -- numerator 0..100
        return (Rate (n % 100))       -- gives fractions like 37/100

-- A non-negative Money amount
newtype Amount = Amount Rational deriving (Show)

instance Arbitrary Amount where
    arbitrary = do
        n <- chooseInteger (0, 1000000)  -- 0 to £10,000 in pennies
        return (Amount (n % 100))        -- gives fractions like 4999/100


-- ─────────────────────────────────────────────
-- Properties — laws that must hold for ALL inputs
-- QuickCheck generates 100 random cases for each and tries to falsify them.
-- If it finds a failure, it SHRINKS the input to the minimal failing example.
-- ─────────────────────────────────────────────

-- PROPERTY 1: A discount always reduces or maintains the price
prop_discountReducesPrice :: Rate -> Amount -> Bool
prop_discountReducesPrice (Rate rate) (Amount price) =
    applyDiscount rate price <= price

-- PROPERTY 2: A zero discount is the identity function
prop_zeroDiscountIsIdentity :: Amount -> Bool
prop_zeroDiscountIsIdentity (Amount price) =
    applyDiscount 0 price == price

-- PROPERTY 3: A 100% discount gives exactly zero
prop_fullDiscountIsZero :: Amount -> Bool
prop_fullDiscountIsZero (Amount price) =
    applyDiscount 1 price == 0

-- PROPERTY 4: Two discounts applied in sequence equal their combined effect
-- Mathematical law: (1 - r1) * (1 - r2) == 1 - combined
prop_discountsCompose :: Rate -> Rate -> Amount -> Bool
prop_discountsCompose (Rate r1) (Rate r2) (Amount price) =
    applyDiscount r1 (applyDiscount r2 price)
    ==
    applyDiscount (1 - (1-r1)*(1-r2)) price

-- PROPERTY 5: Credits-only account is never overdrawn
prop_creditsOnlyNotOverdrawn :: Amount -> Bool
prop_creditsOnlyNotOverdrawn (Amount amount) =
    not (isOverdrawn (Account "test" [Credit "c" amount]))

-- PROPERTY 6: Balance is additive — splitting transactions doesn't change the total
prop_balanceIsAdditive :: [Amount] -> [Amount] -> Bool
prop_balanceIsAdditive amounts1 amounts2 =
    let toTxn (Amount a) = Credit "c" a
        txns1    = map toTxn amounts1
        txns2    = map toTxn amounts2
        combined = Account "t" (txns1 ++ txns2)
        acc1     = Account "t" txns1
        acc2     = Account "t" txns2
    in balance combined == balance acc1 + balance acc2

-- PROPERTY 7: Interest on a positive balance is always >= the original balance
prop_interestIncreasesBalance :: Rate -> Amount -> Bool
prop_interestIncreasesBalance (Rate rate) (Amount amount) =
    let acc = Account "t" [Credit "salary" amount]
    in applyInterest rate acc >= balance acc

-- PROPERTY 8 — INTENTIONALLY BROKEN
-- Wrong law: "any debit causes an overdraft" (false — depends on starting balance)
prop_debitAlwaysOverdraws :: Amount -> Bool
prop_debitAlwaysOverdraws (Amount amount) =
    let acc = Account "t"
                [ Credit "big deposit" 10000
                , Debit  "small charge" (amount + 1)
                ]
    in isOverdrawn acc


-- ─────────────────────────────────────────────
-- Test runner — QuickCheck runs each property
-- with 100 random inputs and reports the results
-- ─────────────────────────────────────────────

run :: Testable prop => String -> prop -> IO ()
run name prop = do
    putStr $ "  " ++ name ++ ": "
    quickCheck prop

main :: IO ()
main = do
    putStrLn "=== QuickCheck Property Tests ==="
    putStrLn "Each property is tested with 100 randomly generated inputs."
    putStrLn "Failing properties are shrunk to the minimal counter-example."
    putStrLn ""

    putStrLn "-- Discount laws --"
    run "discount reduces price"          prop_discountReducesPrice
    run "zero discount is identity"       prop_zeroDiscountIsIdentity
    run "full discount gives zero"        prop_fullDiscountIsZero
    run "discounts compose correctly"     prop_discountsCompose

    putStrLn ""
    putStrLn "-- Account laws --"
    run "credits never cause overdraft"   prop_creditsOnlyNotOverdrawn
    run "balance is additive"             prop_balanceIsAdditive
    run "interest increases balance"      prop_interestIncreasesBalance

    putStrLn ""
    putStrLn "-- Intentionally broken property --"
    run "debit always causes overdraft"   prop_debitAlwaysOverdraws
