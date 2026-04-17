-- Shapes.hs
-- Generates an SVG file visualising Haskell's core concepts:
--   - Algebraic Data Types  (Shape, Colour)
--   - Pattern matching      (rendering each constructor differently)
--   - Pure functions        (every function is Shape -> String)
--   - The IO boundary       (only writeFile touches the outside world)
--
-- Run with:  runghc Shapes.hs
-- Then open: shapes.svg  in any browser

module Main where


-- ─────────────────────────────────────────────
-- Data modelling with ADTs
-- ─────────────────────────────────────────────

-- A Colour is one of exactly three things.
-- The compiler knows all three — it will warn if we miss one.
data Colour = Red | Green | Blue | Purple | Orange

-- A Shape is one of three geometric forms, each carrying its own data.
-- Circle carries a radius.
-- Rectangle carries width and height.
-- Triangle carries a base and height.
-- This is a SUM TYPE: a Shape is Circle OR Rectangle OR Triangle.
data Shape
    = Circle    { radius :: Double }
    | Rectangle { width :: Double, height :: Double }
    | Triangle  { base :: Double, triHeight :: Double }

-- A positioned, coloured shape ready to draw.
-- This is a PRODUCT TYPE: it has ALL of these fields simultaneously.
data Figure = Figure
    { shape  :: Shape
    , colour :: Colour
    , posX   :: Double
    , posY   :: Double
    }


-- ─────────────────────────────────────────────
-- Pure functions: Colour -> SVG string
-- ─────────────────────────────────────────────

colourToHex :: Colour -> String
colourToHex Red    = "#E74C3C"
colourToHex Green  = "#2ECC71"
colourToHex Blue   = "#3498DB"
colourToHex Purple = "#9B59B6"
colourToHex Orange = "#E67E22"


-- ─────────────────────────────────────────────
-- Pure functions: Shape -> SVG geometry string
-- Pattern matching handles each constructor separately.
-- The compiler enforces that every case is covered.
-- ─────────────────────────────────────────────

shapeToSvg :: Figure -> String
shapeToSvg fig =
    let fill   = colourToHex (colour fig)
        cx     = posX fig
        cy     = posY fig
    in case shape fig of

        Circle r ->
            "<circle cx='" ++ show cx ++ "' cy='" ++ show cy ++
            "' r='" ++ show r ++
            "' fill='" ++ fill ++ "' opacity='0.85'/>"

        Rectangle w h ->
            "<rect x='" ++ show (cx - w/2) ++ "' y='" ++ show (cy - h/2) ++
            "' width='" ++ show w ++ "' height='" ++ show h ++
            "' rx='6' fill='" ++ fill ++ "' opacity='0.85'/>"

        Triangle b th ->
            let x1 = cx
                y1 = cy - th/2
                x2 = cx - b/2
                y2 = cy + th/2
                x3 = cx + b/2
                y3 = cy + th/2
                pts = show x1 ++ "," ++ show y1 ++ " " ++
                      show x2 ++ "," ++ show y2 ++ " " ++
                      show x3 ++ "," ++ show y3
            in "<polygon points='" ++ pts ++
               "' fill='" ++ fill ++ "' opacity='0.85'/>"

-- Render the type constructor label below the shape
labelToSvg :: Figure -> String -> String
labelToSvg fig lbl =
    "<text x='" ++ show (posX fig) ++ "' y='" ++ show (posY fig + 75) ++
    "' text-anchor='middle' font-family='monospace' font-size='13'" ++
    " fill='#2C3E50'>" ++ lbl ++ "</text>"

-- Render the human description above the shape
descToSvg :: Figure -> String -> String
descToSvg fig desc =
    "<text x='" ++ show (posX fig) ++ "' y='" ++ show (posY fig - 75) ++
    "' text-anchor='middle' font-family='sans-serif' font-size='12'" ++
    " fill='#7F8C8D'>" ++ desc ++ "</text>"

-- Compose the three layers for a single figure
renderFigure :: Figure -> String -> String
renderFigure fig desc =
    descToSvg fig desc ++ "\n" ++
    shapeToSvg fig     ++ "\n" ++
    labelToSvg fig desc


-- ─────────────────────────────────────────────
-- Build the full SVG document
-- ─────────────────────────────────────────────

svgHeader :: String
svgHeader =
    "<svg xmlns='http://www.w3.org/2000/svg' width='820' height='520'" ++
    " style='background:#F8F9FA;font-family:sans-serif'>\n" ++

    -- Title
    "<text x='410' y='40' text-anchor='middle' font-size='20'" ++
    " font-weight='bold' fill='#2C3E50'>Haskell ADT: data Shape</text>\n" ++

    -- Subtitle
    "<text x='410' y='65' text-anchor='middle' font-size='13'" ++
    " fill='#7F8C8D'>Each constructor carries its own data." ++
    " Pattern matching handles every case.</text>\n" ++

    -- Type definition box
    "<rect x='30' y='85' width='760' height='70' rx='8'" ++
    " fill='#ECF0F1' stroke='#BDC3C7' stroke-width='1'/>\n" ++
    "<text x='50' y='108' font-family='monospace' font-size='13'" ++
    " fill='#8E44AD'>data Shape</text>\n" ++
    "<text x='160' y='108' font-family='monospace' font-size='13'" ++
    " fill='#2C3E50'> = Circle { radius :: Double }</text>\n" ++
    "<text x='160' y='128' font-family='monospace' font-size='13'" ++
    " fill='#2C3E50'> | Rectangle { width :: Double, height :: Double }</text>\n" ++
    "<text x='160' y='148' font-family='monospace' font-size='13'" ++
    " fill='#2C3E50'> | Triangle { base :: Double, triHeight :: Double }</text>\n"

svgFooter :: String
svgFooter =
    -- Bottom annotation
    "<text x='410' y='490' text-anchor='middle' font-size='12'" ++
    " fill='#95A5A6'>Pure functions pattern-match on each constructor." ++
    " The compiler enforces exhaustiveness.</text>\n" ++
    "</svg>"

-- The figures to draw
figures :: [(Figure, String)]
figures =
    [ ( Figure (Circle 55) Blue 160 290
      , "Circle 55.0"
      )
    , ( Figure (Rectangle 110 90) Green 410 290
      , "Rectangle 110.0 90.0"
      )
    , ( Figure (Triangle 110 90) Orange 660 290
      , "Triangle 110.0 90.0"
      )
    ]

buildSvg :: String
buildSvg =
    svgHeader ++
    concatMap (\(fig, desc) -> renderFigure fig desc ++ "\n") figures ++
    svgFooter


-- ─────────────────────────────────────────────
-- IO boundary — the only side-effecting code
-- ─────────────────────────────────────────────

main :: IO ()
main = do
    let filename = "shapes.svg"
    writeFile filename buildSvg
    putStrLn $ "Written to: " ++ filename
    putStrLn "Open shapes.svg in any browser to view the visualisation."
    putStrLn ""
    putStrLn "What this demonstrates:"
    putStrLn "  - ADT: Shape has 3 constructors, each with different fields"
    putStrLn "  - Pattern matching: colourToHex and shapeToSvg handle each case"
    putStrLn "  - Pure functions: every function is data -> String, no side effects"
    putStrLn "  - IO boundary: only writeFile crosses into the real world"
