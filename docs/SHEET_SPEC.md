# Sheet Specification (v1)

Source of truth: `lib/core/omr/sheet_layout.dart`. This file documents it for humans.
**Changing any number here makes previously printed sheets unreadable** — bump the spec
version and keep the old layout selectable if a change is ever needed.

All units are millimetres from the top-left corner of an A4 portrait page (210 × 297).

## Sheet template
Every exam saves a `SheetTemplate` (JSON: config, marker centres, orientation mark, bubble
radius, question / ID / set bubble centres). The scanner reads this saved geometry, so a later
change to the layout code can't silently break sheets that were already printed.
All limits are **proposed** until confirmed by printing and scanning real sheets (open decision D1).

## Fixed features
| Feature | Geometry |
|---|---|
| Corner markers | Solid black squares, 8 × 8, outer edge 10 from page edges. Centres (14,14), (196,14), (196,283), (14,283) |
| Orientation mark | Solid black square 4.5 × 4.5 centred at (30,14) — only beside the top-left marker |
| Bubbles | Circles r = 2.2, outline 0.25 pt-ish thin stroke, **no letter inside** (letters raise fill noise) |
| Bubble pitch | 5.6 horizontally and vertically |

## Header band (y 18–48)
Exam title (optional), details line, and optional "Name" and "Date" write-in lines (y 38). Free
text, not read by the scanner.

## Set code row (optional, A–D)
- Label "Set code", then 4 bubbles at pitch 5.6 with letters A–D printed one pitch above.
- With an ID block: row centre y = 110, label at x = ID grid right + 10, bubbles from label + 20.
- Without an ID block: row centre y = 82 (below the instructions), label at x = 24.

## ID block (optional, 0–10 digits)
- Label at y 50, write-in boxes at y 54 (one per digit).
- Bubble grid: column `d` centre x = 24 + 2.8 + 5.6·d; row `v` (digit 0–9) centre y = 64 + 5.6·v.
- Instructions box to the right of the ID grid.

## Questions
- Top row centre y = 136 with ID block; 96 with set code but no ID block; 72 with neither.
  Last row centre ≤ 272.
- Rows per column: ⌊(272 − top)/5.6⌋ + 1 (25 with ID, 32 with set only, 36 with neither).
- **Never more than 100 questions** (one-page rule, FEATURES.md §3.1).
- Column width = 8 (number label) + options × 5.6 + 4 (gap).
- Columns needed = ⌈questions / maxRows⌉; questions spread evenly across them; the grid is
  centred horizontally.
- Option letters (A–E) printed above each column at y = top − 5.6.

## Capacity
| Options | With ID | Without ID |
|---|---|---|
| 2–5 | 100 | 100 |
All combinations of options, ID digits and set code fit 100 questions; the cap is the
one-page rule, not space.

## Printing guidance (shown in app)
Print at 100 % / "actual size", plain white A4, black or dark ink. Students fill bubbles
completely with a dark pencil or black/blue pen.
