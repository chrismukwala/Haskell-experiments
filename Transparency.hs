-- Transparency.hs
-- Demonstrates referential transparency by building a small
-- price calculator step by step.
--
-- The key property: every named expression below can be replaced
-- with its value anywhere in the program without changing the result.
-- Try it — substitute 'discount' with 0.1 everywhere and nothing changes.

module Main where

-- ─────────────────────────────────────────────
-- Pure values: names that are permanently equal to their definition
-- ─────────────────────────────────────────────

basePrice :: Double
basePrice = 49.99

taxRate :: Double
taxRate = 0.20       -- 20% VAT

discount :: Double
discount = 0.10      -- 10% loyalty discount


-- ─────────────────────────────────────────────
-- Pure functions: output depends ONLY on input
-- No hidden state, no mutation, no surprises
-- ─────────────────────────────────────────────

applyDiscount :: Double -> Double -> Double
applyDiscount rate price = price * (1 - rate)

applyTax :: Double -> Double -> Double
applyTax rate price = price * (1 + rate)

roundTo2dp :: Double -> Double
roundTo2dp x = fromIntegral (round (x * 100) :: Int) / 100


-- ─────────────────────────────────────────────
-- Composition: build bigger transformations from smaller ones
--
-- Because every function is pure, we can chain them freely.
-- 'finalPrice' is not a procedure — it IS the value.
-- ─────────────────────────────────────────────

finalPrice :: Double
finalPrice =
    roundTo2dp
  . applyTax    taxRate
  . applyDiscount discount
  $ basePrice


-- ─────────────────────────────────────────────
-- Referential transparency in action:
-- Each line below produces the SAME result as the one above it.
-- You can freely substitute any name with its definition.
-- ─────────────────────────────────────────────

-- Fully substituted (every name replaced by its literal value):
finalPriceExploded :: Double
finalPriceExploded =
    roundTo2dp
  . applyTax    0.20
  . applyDiscount 0.10
  $ 49.99

-- Using a local pipeline with 'let':
finalPriceWithSteps :: (Double, Double, Double)
finalPriceWithSteps =
    let discounted = applyDiscount discount basePrice   -- 44.991
        taxed      = applyTax taxRate discounted        -- 53.9892
        rounded    = roundTo2dp taxed                  -- 53.99
    in (discounted, taxed, rounded)


-- ─────────────────────────────────────────────
-- IO wrapper — the only place where effects happen
-- Everything above is pure and effect-free.
-- 'main' is where we cross into the real world.
-- ─────────────────────────────────────────────

main :: IO ()
main = do
    putStrLn "=== Price Calculator ==="
    putStrLn ""

    putStrLn $ "Base price:           £" ++ show basePrice
    putStrLn $ "Discount (" ++ show (discount * 100) ++ "%):    -£"
                ++ show (roundTo2dp (basePrice - applyDiscount discount basePrice))
    putStrLn $ "After discount:       £" ++ show (roundTo2dp (applyDiscount discount basePrice))
    putStrLn $ "Tax (" ++ show (taxRate * 100) ++ "%):         +£"
                ++ show (roundTo2dp (applyTax taxRate (applyDiscount discount basePrice) - applyDiscount discount basePrice))
    putStrLn $ "Final price:          £" ++ show finalPrice
    putStrLn ""

    putStrLn "=== Referential Transparency Check ==="
    putStrLn $ "finalPrice == finalPriceExploded? " ++ show (finalPrice == finalPriceExploded)
    putStrLn $ "Intermediate steps: " ++ show finalPriceWithSteps
    putStrLn ""

    putStrLn "Every name above is permanently equal to its value."
    putStrLn "Substitute any name with its definition - the result never changes."
