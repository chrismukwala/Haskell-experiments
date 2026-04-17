-- Gemini31.hs
-- Generates an SVG file visualising a plane with an OK symbol and embedded text
-- as per plane_image.md and the branding preference.
--
-- Run with:  runghc Gemini31.hs
-- Then open: gemini31_plane.svg

module Main where

-- ─────────────────────────────────────────────
-- Pure functions: Structure -> SVG string
-- ─────────────────────────────────────────────

-- | Base SVG frame setup
wrapSvg :: Double -> Double -> String -> String
wrapSvg w h content =
  "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 " 
  ++ show w ++ " " ++ show h ++ "\" width=\"" ++ show w ++ "\" height=\"" ++ show h ++ "\">\n"
  ++ content
  ++ "</svg>\n"

-- | Draw a rectangle
rect :: Double -> Double -> Double -> Double -> String -> String -> Double -> String
rect x y w h fill stroke sw =
  "  <rect x=\"" ++ show x ++ "\" y=\"" ++ show y ++ "\" width=\"" ++ show w ++ "\" height=\"" ++ show h 
  ++ "\" fill=\"" ++ fill ++ "\" stroke=\"" ++ stroke ++ "\" stroke-width=\"" ++ show sw ++ "\" />\n"

-- | Draw a path
path :: String -> String -> String -> Double -> String
path d fill stroke sw =
  "  <path d=\"" ++ d ++ "\" fill=\"" ++ fill ++ "\" stroke=\"" ++ stroke ++ "\" stroke-width=\"" ++ show sw ++ "\" />\n"

-- | Draw a circle
circle :: Double -> Double -> Double -> String -> String -> Double -> String
circle cx cy r fill stroke sw =
  "  <circle cx=\"" ++ show cx ++ "\" cy=\"" ++ show cy ++ "\" r=\"" ++ show r 
  ++ "\" fill=\"" ++ fill ++ "\" stroke=\"" ++ stroke ++ "\" stroke-width=\"" ++ show sw ++ "\" />\n"

-- | Draw text
text :: Double -> Double -> String -> Double -> String -> String -> String -> String
text x y fill fontsz weight anchor txt =
  "  <text x=\"" ++ show x ++ "\" y=\"" ++ show y ++ "\" fill=\"" ++ fill 
  ++ "\" font-size=\"" ++ show fontsz ++ "\" font-family=\"Arial, sans-serif\" font-weight=\"" ++ weight 
  ++ "\" text-anchor=\"" ++ anchor ++ "\">" ++ txt ++ "</text>\n"

-- | The complete airplane figure
airplaneSvg :: String
airplaneSvg = concat
  [ -- Wings
    path "M 400 300 L 400 200 L 300 200 Z" "#A0A0A0" "#333333" 2
  , path "M 400 300 L 400 400 L 300 400 Z" "#A0A0A0" "#333333" 2
    -- Fuselage
  , rect 100 270 400 60 "#C0C0C0" "#333333" 2
    -- Nose
  , path "M 500 270 C 530 270 550 285 550 300 C 550 315 530 330 500 330 Z" "#C0C0C0" "#333333" 2
    -- Tail
  , path "M 100 270 L 100 240 L 150 270 Z" "#A0A0A0" "#333333" 2
  , path "M 100 330 L 100 360 L 150 330 Z" "#A0A0A0" "#333333" 2
    -- Engine (top and bottom)
  , circle 380 230 15 "#808080" "#333333" 1.5
  , circle 380 370 15 "#808080" "#333333" 1.5
    -- Windows
  , rect 200 285 20 10 "#87CEEB" "#555555" 1
  , rect 240 285 20 10 "#87CEEB" "#555555" 1
  , rect 280 285 20 10 "#87CEEB" "#555555" 1
  , rect 320 285 20 10 "#87CEEB" "#555555" 1
    -- OK Badge Circle
  , circle 350 300 40 "#FFFFFF" "#1A1A6C" 2
    -- OK Symbol (simplified path)
  , path "M 340 310 Q 330 280 345 270 Q 360 280 350 310 Q 370 290 360 320 Z" "#1A1A6C" "none" 0
  ]

-- | Assembly of the final image, including text overlays
image :: String
image = wrapSvg 800 600 $ airplaneSvg ++ textOverlays
  where
    textOverlays = concat
      [ text 400 45 "#1A1A6C" 36 "bold" "middle" "GPT 5.3 Codex"
      , text 400 85 "#1A1A6C" 22 "bold" "middle" "gemini 3.1"
      , text 350 305 "#FFFFFF" 12 "bold" "middle" "OK"
      ]

-- ─────────────────────────────────────────────
-- The IO boundary
-- ─────────────────────────────────────────────

main :: IO ()
main = do
    let filename = "gemini31_plane.svg"
    putStrLn $ "Generating " ++ filename ++ "..."
    writeFile filename image
    putStrLn "Done! Open the SVG file in your browser to view."
