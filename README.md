# Haskell Experiments

A collection of small Haskell programs I wrote while learning the language. The focus was on understanding core concepts — algebraic data types, pattern matching, pure functions, referential transparency, and property-based testing — and on using different AI models to generate SVG images from Haskell code.

## What's Inside

| File | What it explores |
|---|---|
| `Account.hs` | A bank account tracker using exact `Rational` arithmetic, algebraic data types, and pure functions with an IO boundary for display. |
| `Transparency.hs` | Referential transparency in action — a price calculator where every named value can be freely substituted with its definition. |
| `Shapes.hs` | Generates an SVG visualising Haskell's `data Shape` ADT, using pattern matching to render circles, rectangles, and triangles. |
| `Gemini31.hs` | Generates an SVG of an airplane with an OK badge, built with pure helper functions for SVG primitives. Used Gemini 3.1 to assist with the geometry. |
| `PropertyTests.hs` | Property-based tests with QuickCheck — custom generators, seven passing laws, and one intentionally broken property to demonstrate shrinking. |
| `plan image.md` | Design spec for the airplane SVG (colour scheme, layout, data model). |
| `plane_image.md` | Notes on the final SVG output and verification. |

## Running

Each `.hs` file has a `Main` module and can be run directly:

```bash
runghc Account.hs
runghc Transparency.hs
runghc Shapes.hs        # writes shapes.svg
runghc Gemini31.hs      # writes gemini31_plane.svg
runghc PropertyTests.hs # requires QuickCheck
```

## AI Models Used

Different AI models were used during these experiments to help generate SVG image code and to explore Haskell concepts:

- **Gemini 3.1** — assisted with the airplane SVG geometry (`Gemini31.hs`)
- **GPT 5.3 Codex** — branding text embedded in SVG outputs

## Licence

[MIT](LICENSE)
