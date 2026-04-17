-- Account.hs
-- A simple bank account tracker using Rational arithmetic.
--
-- Key idea: all money is stored as exact fractions (Rational).
-- We only convert to a decimal string at the very last moment,
-- when printing to the screen. Every calculation in between is exact.

module Main where

import Data.Ratio (Rational, (%))
import Data.List  (intercalate)


-- ─────────────────────────────────────────────
-- Types
-- ─────────────────────────────────────────────

-- A type alias: 'Money' is just a name for Rational.
-- The compiler will now enforce that we never accidentally
-- mix Money with a plain Double.
type Money = Rational

-- A transaction is either a credit (money in) or a debit (money out),
-- paired with a description.
-- This is an Algebraic Data Type (ADT) — a sum type.
data Transaction
    = Credit String Money
    | Debit  String Money

-- An account has an owner name and a list of transactions.
-- This is a product type — it has BOTH a name AND a list.
data Account = Account
    { owner        :: String
    , transactions :: [Transaction]
    }


-- ─────────────────────────────────────────────
-- Pure functions — no IO, no side effects
-- ─────────────────────────────────────────────

-- Extract the signed value of a transaction
-- Credits are positive, debits are negative
transactionValue :: Transaction -> Money
transactionValue (Credit _ amount) =  amount
transactionValue (Debit  _ amount) = -amount

-- Calculate the current balance by folding over all transactions
-- foldr (+) 0 sums a list — here we sum signed transaction values
balance :: Account -> Money
balance acc = foldr (+) 0 (map transactionValue (transactions acc))

-- Apply an interest rate to the current balance
-- Rate is expressed as a fraction: 5% = 5 % 100
applyInterest :: Rational -> Account -> Money
applyInterest rate acc = balance acc * (1 + rate)

-- Check whether an account is overdrawn
isOverdrawn :: Account -> Bool
isOverdrawn acc = balance acc < 0


-- ─────────────────────────────────────────────
-- Display helpers — convert Rational to a readable string
-- Only called at the boundary between pure logic and IO
-- ─────────────────────────────────────────────

-- Show a Money value as a 2dp decimal string
-- This is the ONE place where we introduce approximation (for display only)
showMoney :: Money -> String
showMoney m =
    let sign    = if m < 0 then "-" else ""
        pos     = abs m
        pounds  = floor pos :: Int
        pennies = round ((pos - fromIntegral pounds) * 100) :: Int
        pStr    = if pennies < 10 then "0" ++ show pennies else show pennies
    in sign ++ "£" ++ show pounds ++ "." ++ pStr

-- Show a single transaction as a formatted line
showTransaction :: Transaction -> String
showTransaction (Credit desc amount) =
    "  + " ++ showMoney amount ++ "  " ++ desc
showTransaction (Debit desc amount) =
    "  - " ++ showMoney amount ++ "  " ++ desc


-- ─────────────────────────────────────────────
-- Sample data
-- ─────────────────────────────────────────────

myAccount :: Account
myAccount = Account
    { owner = "Chris"
    , transactions =
        [ Credit "Opening deposit"    (1000 % 1)
        , Credit "Salary"             (2500 % 1)
        , Debit  "Rent"               (950  % 1)
        , Debit  "Groceries"          (87   % 1)
        , Debit  "Electricity bill"   (63   % 1)
        , Credit "Freelance invoice"  (450  % 1)
        , Debit  "Restaurant"         (47   % 1)
          -- A tricky amount: one third of a pound — exact in Rational,
          -- impossible to store exactly in Double
        , Debit  "Odd charge"         (1    % 3)
        ]
    }

-- Annual interest rate: 3.5% = 7/200 exactly
interestRate :: Rational
interestRate = 7 % 200


-- ─────────────────────────────────────────────
-- IO — the only place where effects happen
-- ─────────────────────────────────────────────

main :: IO ()
main = do
    putStrLn $ "=== Account: " ++ owner myAccount ++ " ==="
    putStrLn ""

    putStrLn "Transactions:"
    mapM_ (putStrLn . showTransaction) (transactions myAccount)
    putStrLn ""

    let bal = balance myAccount
    putStrLn $ "Current balance:      " ++ showMoney bal
    putStrLn $ "Overdrawn?            " ++ show (isOverdrawn myAccount)
    putStrLn ""

    let withInterest = applyInterest interestRate myAccount
    putStrLn $ "Balance after " ++ show (interestRate * 100) ++ "% interest:  " ++ showMoney withInterest
    putStrLn ""

    putStrLn "=== Exactness check ==="
    putStrLn "The 'odd charge' was 1/3 of a pound."
    putStrLn $ "Stored as Rational:   " ++ show bal ++ "  (exact fraction)"
    putStrLn $ "As Double would be:   " ++ show (fromRational bal :: Double) ++ "  (approximation)"
    putStrLn "Notice: the Rational form is exact; the Double form has trailing digits."
