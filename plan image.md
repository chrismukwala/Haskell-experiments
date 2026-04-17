# Plan: Haskell SVG Generator — Airplane with OK Hand Symbol

## 1. Visual Specification

**Viewing angle:** Top-down (plan view) — wings extend left/right, nose points right.

**Colour scheme:**

| Element | Fill | Stroke | Stroke-width |
|---|---|---|---|
| Fuselage | `#C0C0C0` (silver) | `#333333` | 2 |
| Wings | `#A0A0A0` (darker silver) | `#333333` | 2 |
| Vertical stabilizer | `#A0A0A0` | `#333333` | 2 |
| Horizontal stabilizer | `#A0A0A0` | `#333333` | 2 |
| Engine nacelles | `#808080` | `#333333` | 1.5 |
| Windows | `#87CEEB` (sky blue) | `#555555` | 1 |
| OK symbol badge circle | `#FFFFFF` | `#1A1A6C` | 2 |
| OK symbol hand | `#1A1A6C` (dark navy) | `none` | 0 |

**Size relationship:** OK symbol is ~20% of fuselage length, centred on the fuselage body. A white circular badge sits behind the hand for contrast.

---

## 2. Project Structure

```
plane-svg/
├── plane-svg.cabal
├── src/
│   ├── Svg/
│   │   ├── Document.hs       -- SvgDoc type, smart constructor, viewBox
│   │   ├── Primitives.hs     -- SvgElement ADT
│   │   ├── Attributes.hs     -- Attrs record, defaultAttrs, builder helpers
│   │   ├── Escape.hs         -- escapeXml for both text content and attribute values
│   │   └── Render.hs         -- renderDoc :: SvgDoc -> Text, renderElement
│   ├── Plane.hs              -- airplane geometry (fuselage, wings, tail, stabilizers, engines, windows)
│   ├── OkSymbol.hs           -- OK hand gesture geometry
│   └── Main.hs               -- compose & write to file
├── test/
│   ├── Spec.hs               -- test runner (hspec-discover or manual)
│   ├── Svg/
│   │   ├── PrimitivesSpec.hs
│   │   ├── DocumentSpec.hs
│   │   ├── EscapeSpec.hs
│   │   └── RenderSpec.hs
│   ├── PlaneSpec.hs
│   ├── OkSymbolSpec.hs
│   └── IntegrationSpec.hs
└── output/
    └── plane_ok.svg
```

---

## 3. Data Model

```haskell
{-# LANGUAGE OverloadedStrings #-}

module Svg.Primitives where

import Data.Text (Text)

-- | A single SVG element in the document tree.
data SvgElement
    = Path     Attrs PathData
    | Circle   Attrs Double Double Double              -- cx cy r
    | Ellipse  Attrs Double Double Double Double       -- cx cy rx ry
    | Rect     Attrs Double Double Double Double       -- x y w h
    | Polygon  Attrs [(Double, Double)]
    | Polyline Attrs [(Double, Double)]
    | Line     Attrs Double Double Double Double       -- x1 y1 x2 y2
    | Group    Attrs [SvgElement]
    | SvgText  Attrs Double Double Text                -- renamed from Text to avoid Data.Text clash
    deriving (Show, Eq)

-- | Prevents arbitrary text from being passed as SVG path commands.
newtype PathData = PathData Text
    deriving (Show, Eq)

-- | SVG element attributes. All fields use Text (not String) for
--   consistency with the rendering pipeline.
data Attrs = Attrs
    { attrFill        :: Maybe Text
    , attrStroke      :: Maybe Text
    , attrStrokeWidth :: Maybe Double
    , attrOpacity     :: Maybe Double
    , attrFillOpacity :: Maybe Double
    , attrFillRule    :: Maybe Text      -- "nonzero" | "evenodd"
    , attrId          :: Maybe Text
    , attrClass       :: Maybe Text
    , attrTransform   :: Maybe Text
    , attrExtra       :: [(Text, Text)]  -- escape hatch for one-off SVG attributes
    } deriving (Show, Eq)

-- | Position record to avoid bare-Double parameter swaps.
data Position = Position
    { posX :: Double
    , posY :: Double
    } deriving (Show, Eq)

-- | The root SVG document.
data SvgDoc = SvgDoc
    { svgWidth    :: Double
    , svgHeight   :: Double
    , svgViewBox  :: (Double, Double, Double, Double)
    , svgChildren :: [SvgElement]
    } deriving (Show, Eq)
```

---

## 4. Module Responsibilities

| Module | Responsibility |
|---|---|
| `Svg.Attributes` | `Attrs` type, `defaultAttrs`, builder helpers (`withFill`, `withStroke`, etc.) using `Text`. Exports `Position`. |
| `Svg.Primitives` | `SvgElement` ADT constructors, `PathData` newtype. |
| `Svg.Escape` | `escapeXml :: Text -> Builder` — escapes `&`, `<`, `>`, `"`, `'` for both text content and attribute values. Used by `Render`. |
| `Svg.Document` | `SvgDoc` type, smart constructor `mkSvgDoc` returning `Either Text SvgDoc` — rejects non-positive dimensions. |
| `Svg.Render` | `renderDoc :: SvgDoc -> Text`, `renderElement :: SvgElement -> Builder` — walks the ADT, emits XML via `Data.Text.Lazy.Builder`, delegates all escaping to `Svg.Escape`. |
| `Plane` | `planeGroup :: Double -> Double -> SvgElement` — returns a `Group` with `id="plane"` containing fuselage, wings, horizontal stabilizer, vertical stabilizer, engine nacelles, and windows. Requires positive dimensions. |
| `OkSymbol` | `okSymbol :: Position -> Double -> SvgElement` — returns a `Group` with `id="ok-symbol"` containing badge circle, thumb-index ring (closed Bézier with `fill-rule="evenodd"`), palm, and three extended finger paths. Paths authored relative to local origin `(0,0)`, positioned via `translate(cx,cy) scale(s)`. |
| `Main` | Compose plane group (with OK symbol nested inside, **after** fuselage for correct z-order), render, write to file. |

---

## 5. Implementation Steps

1. **`Svg.Escape`** — Implement `escapeXml`. This is load-bearing for correctness and must be written first.
2. **`Svg.Attributes`** — Define `Attrs` record (all `Text` fields), `defaultAttrs`, modifier functions (`withFill`, `withStroke`, `withId`, `withTransform`, etc.). Enable `OverloadedStrings`.
3. **`Svg.Primitives`** — Define the `SvgElement` sum type. Constructor `SvgText` (not `Text`) to avoid `Data.Text` name clash. Include `Polygon`, `Polyline`, and `Line`.
4. **`Svg.Render`** — Pattern-match on `SvgElement`, emit well-formed XML via `Data.Text.Lazy.Builder`. Use `escapeXml` for all text content **and** attribute values. Ensure `Group` always emits `<g>...</g>` (never self-closing).
5. **`Svg.Document`** — Smart constructor validates viewBox (all positive dimensions). `renderDoc` wraps children in `<svg xmlns="http://www.w3.org/2000/svg" viewBox="...">`.
6. **`Plane`** — Top-down view. Components:
   - **Fuselage:** `Path` with cubic Béziers (`C`), tapered nose (right), narrowing tail (left).
   - **Wings:** `Polygon` (≥ 3 points), extending above/below fuselage.
   - **Vertical stabilizer:** `Polygon`, above the tail section.
   - **Horizontal stabilizer:** `Polygon`, small wings at the tail.
   - **Engine nacelles:** Two `Ellipse` elements, one under each wing.
   - **Windows:** Row of small `Circle` elements along the fuselage.
   - All wrapped in a `Group` with `id="plane"`.
7. **`OkSymbol`** — OK hand gesture, all paths relative to local `(0,0)`:
   - **Badge:** `Circle` with white fill behind the hand for contrast.
   - **Thumb-index ring:** Closed Bézier `Path` using `C`/`S`/`Z` commands, with `fill-rule="evenodd"` to create the hole.
   - **Palm:** `Path` (non-optional — provides visual anchor for the fingers).
   - **Three fingers:** Individual `Path` elements using `C`/`S` (smooth cubic) for knuckle bends, closed with `Z`.
   - Group transform: `translate(cx,cy) scale(s)`.
   - Filled with dark navy (`#1A1A6C`), no stroke.
8. **`Main`** — Assemble: OK symbol placed **inside** the plane group, **after** the fuselage element (z-order: later = on top). Render, write to `output/plane_ok.svg`.

### Z-Ordering (document order = paint order)

```
<g id="plane">
  <path ... />          ← fuselage (painted first, behind everything)
  <polygon ... />       ← wings
  <polygon ... />       ← horizontal stabilizer
  <polygon ... />       ← vertical stabilizer
  <ellipse ... />       ← engine L
  <ellipse ... />       ← engine R
  <circle ... /> × N    ← windows
  <g id="ok-symbol">    ← painted last, on top of fuselage
    <circle ... />      ← white badge background
    <path ... />        ← hand
  </g>
</g>
```

### Attribute Inheritance Note

The plane group must **not** set `fill` or `stroke` at the group level — each child element sets its own. Otherwise the OK symbol would inherit the plane's fill colour.

### Stroke Scaling Note

Because the OK symbol uses `scale(s)`, stroke-widths are also scaled. Either:
- Use `vector-effect="non-scaling-stroke"` (via `attrExtra`), or
- Set `stroke="none"` on the OK hand (current plan — filled silhouette, no stroke).

---

## 6. Test Plan

### A. Unit Tests — `EscapeSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | `escapeXml "a&b"` → `"a&amp;b"` | Exact match |
| 2 | `escapeXml "a<b>c"` → `"a&lt;b&gt;c"` | Exact match |
| 3 | `escapeXml "she said \"hi\""` → `"she said &quot;hi&quot;"` | Exact match |
| 4 | `escapeXml "it's"` → `"it&apos;s"` | Exact match |
| 5 | `escapeXml "clean"` → `"clean"` (no change) | Exact match |
| 6 | `escapeXml ""` → `""` | Exact match |

### B. Unit Tests — `PrimitivesSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | `renderElement (Rect attrs 0 0 100 50)` contains `<rect` with correct attributes | Substring |
| 2 | `renderElement (Circle attrs 50 50 25)` contains `cx="50"` | Substring |
| 3 | `renderElement (Path attrs (PathData "M0 0 L10 10"))` emits `<path d="M0 0 L10 10"/>` | Regex |
| 4 | `renderElement (Group attrs [])` produces `<g ...></g>` (not self-closing) | Exact structure |
| 5 | `renderElement (SvgText attrs 0 0 "A&B")` escapes `&` to `&amp;` | Substring |
| 6 | `defaultAttrs` renders no fill/stroke attributes | Absence check |
| 7 | `renderElement (Polygon attrs [(0,0),(10,0),(5,10)])` contains `<polygon points="0,0 10,0 5,10"` | Substring |
| 8 | `renderElement (Line attrs 0 0 100 100)` contains `<line` with x1, y1, x2, y2 | Substring |
| 9 | Element with `attrTransform = Just "rotate(45)"` contains `transform="rotate(45)"` | Substring |
| 10 | Element with `attrExtra = [("data-name","test")]` renders `data-name="test"` | Substring |
| 11 | Element with `attrFillRule = Just "evenodd"` renders `fill-rule="evenodd"` | Substring |
| 12 | `fill="none"` + `stroke="#000"` + `strokeWidth=2` renders all three correctly | Substring |

### C. Unit Tests — `DocumentSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | `renderDoc` output starts with `<svg` and ends with `</svg>` | Prefix/suffix |
| 2 | Output contains `xmlns="http://www.w3.org/2000/svg"` | Substring |
| 3 | `viewBox` attribute matches `"0 0 800 600"` for given dimensions | Exact attribute |
| 4 | Empty document (no children) is well-formed XML | `xml-conduit` parse |
| 5 | `mkSvgDoc 0 600 ...` returns `Left` (rejects zero width) | Pattern match |
| 6 | `mkSvgDoc 800 (-1) ...` returns `Left` (rejects negative height) | Pattern match |

### D. Unit Tests — `RenderSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | Nested groups produce balanced `<g>`...`</g>` | Tag counting |
| 2 | `Nothing` fields in `Attrs` omit those attributes entirely | Absence check |
| 3 | `attrStrokeWidth (Just 0)` still emits `stroke-width="0"` | Presence check |
| 4 | Attribute values containing `"` are escaped to `&quot;` | Substring |

### E. Unit Tests — `PlaneSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | `planeGroup 800 600` returns a `Group` with `attrId == Just "plane"` | Pattern match |
| 2 | Group is non-empty | `not . null . children` |
| 3 | Fuselage element is a `Path` (first child, pattern match) | `case` match |
| 4 | Wings element is a `Polygon` with ≥ 3 points | `length pts >= 3` |
| 5 | Vertical stabilizer element is present (a `Polygon`) | Pattern match |
| 6 | Engine nacelles present (two `Ellipse` elements) | Count = 2 |
| 7 | All coordinates within `(0,0)–(800,600)` bounds: `x <= w AND y <= h` | Fold + check |
| 8 | `planeGroup 0 0` — does not crash, returns empty or error-handled result | Evaluate succeeds |
| 9 | `planeGroup (-10) (-10)` — handles gracefully | No exception |

### F. Unit Tests — `OkSymbolSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | `okSymbol (Position 400 300) 1.0` produces a `Group` | Pattern match |
| 2 | Group has `attrId == Just "ok-symbol"` | Field check |
| 3 | Group contains ≥ 5 sub-elements (badge + ring + palm + 3 fingers) | `length children >= 5` |
| 4 | `attrTransform` contains `"translate(400.0,300.0)"` | Substring |
| 5 | `okSymbol (Position 0 0) 2.0` has `"scale(2.0)"` in transform | Substring |
| 6 | One sub-element is a `Circle` (the badge) | Pattern match |
| 7 | At least one `Path` has `attrFillRule == Just "evenodd"` (the ring) | Filter + check |
| 8 | All paths are closed (path data ends with `Z`) | Text suffix check |

### G. Property Tests — QuickCheck

| # | Property | Generator | Notes |
|---|---|---|---|
| 1 | Every `SvgElement` renders to text with balanced open/close or self-closing tags | `Arbitrary SvgElement` via `sized` | Use `sized` with logarithmic depth for nested `Group`s to prevent infinite trees |
| 2 | Rendered `SvgText` content never contains raw `&`, `<`, `>` outside tags | `Arbitrary Text` as content | Generator includes adversarial strings: `"<script>"`, `"a&b"`, `"x\"y"` |
| 3 | `renderDoc` always includes a `viewBox` with 4 numeric components | `Arbitrary` positive `Double` for w/h | |
| 4 | Arbitrarily nested `Group`s have matching `<g>`/`</g>` count | `Arbitrary` nested `Group` tree via `sized` | Depth limit via `sized` with `n `div` 2` shrinking |
| 5 | For any positive `(w, h)`, all coords in `planeGroup w h` satisfy `x <= w AND y <= h` independently | `Positive Double` pairs | Tightened from `<= max(w,h)` |
| 6 | `renderElement` is total — never throws for any valid `SvgElement` | `Arbitrary SvgElement` | `ioProperty` with `evaluate (force ...)` |
| 7 | `escapeXml` is idempotent on already-escaped text: `escapeXml . escapeXml` round-trips predictably | `Arbitrary Text` | Double-escaping produces `&amp;amp;` etc. — verify no data loss |

### H. Integration Tests — `IntegrationSpec`

| # | Test | Assertion |
|---|---|---|
| 1 | Full `renderDoc` output parses as XML with `xml-conduit` | Parse succeeds |
| 2 | Exactly one `<svg>` root element | XPath / cursor check |
| 3 | Minimum element count ≥ 15 via XML cursor traversal | Count check (more meaningful than byte length) |
| 4 | Element with `id="plane"` exists | XPath query |
| 5 | Element with `id="ok-symbol"` exists | XPath query |
| 6 | `"ok-symbol"` group is a descendant of `"plane"` group | Tree traversal |
| 7 | All `id` attributes are unique | Collect via fold, `Set.size == length` |
| 8 | All numeric coordinates in path `d=` and positional attributes fall within viewBox | Parse numbers, compare bounds |
| 9 | Golden file regression — normalized comparison (sort attributes, strip whitespace) using `hspec-golden` | DOM-level diff or normalized text diff |

### Golden File Process

- The **first golden file must be manually opened in a browser and visually verified** before committing.
- Use `hspec-golden --update` to regenerate after intentional changes.
- Normalize before comparison: sort attribute order, strip insignificant whitespace, normalize float precision to avoid false failures.

---

## 7. Dependencies (`plane-svg.cabal`)

```cabal
cabal-version: 2.4
name:          plane-svg
version:       0.1.0.0

executable plane-svg
  main-is:       Main.hs
  hs-source-dirs: src
  other-modules:
    Svg.Attributes
    Svg.Document
    Svg.Escape
    Svg.Primitives
    Svg.Render
    Plane
    OkSymbol
  build-depends:
      base       >= 4.14 && < 5
    , text       >= 1.2
  default-language: Haskell2010
  default-extensions: OverloadedStrings

test-suite plane-svg-tests
  type:          exitcode-stdio-1.0
  main-is:       Spec.hs
  hs-source-dirs: test
  other-modules:
    Svg.PrimitivesSpec
    Svg.DocumentSpec
    Svg.EscapeSpec
    Svg.RenderSpec
    PlaneSpec
    OkSymbolSpec
    IntegrationSpec
  build-depends:
      base       >= 4.14 && < 5
    , text       >= 1.2
    , hspec      >= 2.7
    , QuickCheck >= 2.14
    , hspec-golden >= 0.1
    , xml-conduit >= 1.9
    , deepseq    >= 1.4      -- for evaluate/force in totality property test
    , plane-svg
  default-language: Haskell2010
  default-extensions: OverloadedStrings
```

---

## 8. Build & Run

```bash
cabal build
cabal test --test-show-details=streaming
cabal run plane-svg        # writes output/plane_ok.svg
# Open output/plane_ok.svg in a browser to visually verify
```

---

## 9. Key Design Decisions (Post-Review)

| Decision | Rationale |
|---|---|
| `Text` everywhere, `OverloadedStrings` enabled | Avoids `pack`/`unpack` bugs and performance overhead (review: CRITICAL) |
| `SvgText` not `Text` for the text element constructor | Avoids name clash with `Data.Text.Text` (review: WARNING) |
| `Position` record for coordinates | Prevents accidental swap of `Double` parameters (review: WARNING) |
| Dedicated `Svg.Escape` module | Single `escapeXml` function for both text content and attribute values — covers `&`, `<`, `>`, `"`, `'` (review: WARNING) |
| `attrExtra :: [(Text, Text)]` escape hatch | Allows one-off SVG attributes (`vector-effect`, `data-*`) without modifying the ADT (review: WARNING) |
| `attrFillRule` field | Required for the OK ring's `evenodd` hole (review: WARNING) |
| Palm is non-optional | Without it, fingers + ring look like abstract squiggles (review: WARNING) |
| OK symbol uses filled silhouette, `stroke="none"` | Avoids stroke-scaling issues under `scale()` transform (review: WARNING) |
| Explicit z-ordering documented | OK symbol placed after fuselage in document order (review: WARNING) |
| No `fill`/`stroke` on the plane `<g>` | Prevents attribute inheritance bleeding into the OK symbol (review: WARNING) |
| Smart constructor rejects zero/negative dimensions | Edge cases tested explicitly (review: CRITICAL) |
| `sized` with depth limit for QuickCheck generators | Prevents infinite tree generation in nested `Group` properties (review: WARNING) |
| Golden file normalized before comparison | Prevents false failures from attribute reordering or float formatting (review: WARNING) |
