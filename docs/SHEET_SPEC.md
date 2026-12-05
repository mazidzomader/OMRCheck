# Sheet Specification (v1)

Source of truth: `lib/core/omr/sheet_layout.dart`. This file documents it for humans.
**Changing any number here makes previously printed sheets unreadable** — bump the spec
version and keep the old layout selectable if a change is ever needed.

All units are millimetres from the top-left corner of an A4 portrait page (210 × 297).

## Fixed features
| Feature | Geometry |
|---|---|
| Corner markers | Solid black squares, 8 × 8, outer edge 10 from page edges. Centres (14,14), (196,14), (196,283), (14,283) |
| Orientation mark | Solid black square 4.5 × 4.5 centred at (30,14) — only beside the top-left marker |
| Bubbles | Circles r = 2.2, outline 0.25 pt-ish thin stroke, **no letter inside** (letters raise fill noise) |
| Bubble pitch | 5.6 horizontally and vertically |

## Header band (y 18–48)
Title, exam name, "Name", "Class/Section", "Date" lines. Free text — not read by the scanner.

## ID block (optional, 0–10 digits)
- Label at y 50, write-in boxes at y 54 (one per digit).
- Bubble grid: column `d` centre x = 24 + 2.8 + 5.6·d; row `v` (digit 0–9) centre y = 64 + 5.6·v.
- Instructions box to the right of the ID grid.

## Questions
- Top row centre y = 136 with ID block, 72 without. Last row centre ≤ 272.
- Rows per column: 25 with ID, 36 without (computed: ⌊(272 − top)/5.6⌋ + 1).
- Column width = 8 (number label) + options × 5.6 + 4 (gap).
- Columns needed = ⌈questions / maxRows⌉; questions spread evenly across them; the grid is
  centred horizontally.
- Option letters (A–E) printed above each column at y = top − 5.6.

## Capacity
| Options | With ID | Without ID |
|---|---|---|
| 4 | 100 | 144 |
| 5 | 100 | 144 |

## Printing guidance (shown in app)
Print at 100 % / "actual size", plain white A4, black or dark ink. Students fill bubbles
completely with a dark pencil or black/blue pen.
