# UI Guide (v2: "Ink & Paper")

OMRCheck is a tool for teachers. It should feel like a well-made gradebook and a good
pen: calm, precise and trustworthy. It must never look like a generic AI-generated app.

## Who we design for
- School and coaching-centre teachers, often marking 40–200 sheets in one sitting.
- Usually on a mid-range or budget Android phone, sometimes in a dim classroom or staff room.
- They care about accuracy, speed and being able to trust (and defend) every mark.
- Many are not "app people". Every screen must be obvious on first use.

## Design principles
1. **Quiet confidence.** Restraint over decoration. If an element doesn't help a teacher mark
   sheets, remove it.
2. **Paper first.** The app echoes what teachers already know: white paper, dark ink, a red pen
   for mistakes, ruled lines, a register.
3. **Numbers are the hero.** Scores, rolls and counts are the most important content. Set them
   large, with tabular figures and clear alignment.
4. **Uncertainty is visible, never alarming.** Flagged answers use a calm ochre, not
   flashing warnings.
5. **One primary action per screen.** Everything else is secondary or tucked away.

## Anti-slop rules (hard rules)
Do **not** use:
- Gradients, glows, glassmorphism, blurred blobs or "aurora" backgrounds.
- Sparkle or magic-wand icons, robot imagery, or the words "AI-powered", "smart" or "magic" in the UI.
- Emoji anywhere in the UI.
- Pastel tinted pills and chips scattered across cards; at most one status label per row.
- A large circular tinted icon above every empty state.
- Oversized rounded corners. Radii are 8 dp for cards/inputs and 6 dp for buttons. Only chips and
  bubbles are fully round.
- Default Material seed palettes (e.g. teal/purple from `ColorScheme.fromSeed`) used unmodified.
- Drop shadows for depth. Use hairline borders and surface contrast instead.
- Exclamation marks or cheerful filler copy ("Awesome!", "Let's go!", "Oops!").
- Centred body text longer than one line.

## Colour

### Light ("paper")
| Role | Token | Hex | Use |
|---|---|---|---|
| Background | `paper` | `#FAF8F3` | App background (warm off-white) |
| Surface | `sheet` | `#FFFFFF` | Cards, sheets, dialogs |
| Surface alt | `ledger` | `#F2EFE7` | Table headers, grouped sections |
| Hairline | `rule` | `#E3DED3` | Dividers, card borders (1 dp) |
| Primary | `ink` | `#1F2A44` | Primary buttons, selected states, headings accent |
| On primary | `onInk` | `#FFFFFF` | |
| Text | `text` | `#1B1C1F` | Body and headings |
| Text secondary | `textMuted` | `#5B5E66` | Labels, meta |
| Correct | `correct` | `#2E6B3F` | Correct answers (muted forest green) |
| Wrong | `redPen` | `#B3261E` | Wrong answers; the teacher's red pen |
| Needs review | `ochre` | `#946000` | Flagged / unclear readings |
| Blank | `graphite` | `#85888E` | Unanswered |

### Dark ("slate")
| Token | Hex |
|---|---|
| `paper` | `#121417` |
| `sheet` | `#1A1D22` |
| `ledger` | `#22262C` |
| `rule` | `#2E333A` |
| `ink` | `#A9B8DA` (primary on dark) |
| `onInk` | `#121417` |
| `text` | `#E7E5E0` |
| `textMuted` | `#A3A6AD` |
| `correct` | `#7DBF8E` |
| `redPen` | `#F08A80` |
| `ochre` | `#E0A940` |
| `graphite` | `#8E9299` |

Rules:
- Colour carries meaning only for outcomes (correct, wrong, review, blank). Everything else is
  ink on paper.
- Never use colour alone: pair it with an icon or label (✓ / ✕ / "Check") for colour-blind users.
- All text must meet WCAG AA contrast (4.5:1 body, 3:1 large). Verify new pairs before use.
- Tokens live in `lib/ui/theme/`. Widgets never use raw hex values.

## Typography
| Role | Typeface | Notes |
|---|---|---|
| Headings, exam names, big scores | **Source Serif 4** (SemiBold) | Gives the "printed register" feel |
| UI, body, labels | **IBM Plex Sans** | Clear at small sizes; tabular figures |
| Numbers in tables/scores | IBM Plex Sans, `tabularFigures` | Columns of marks must align |
| Bangla (later) | **Noto Serif Bengali** / **Noto Sans Bengali** | Matching serif/sans pair |

- Fonts are **bundled as assets** (OFL licence), never fetched at runtime. The app is offline-first.
- Scale: Display 34 (serif), Title 22 (serif), Heading 18 (serif), Body 15 (sans), Label 13 (sans),
  Caption 12 (sans). Line height 1.4 for body.
- Sentence case everywhere ("Answer key", not "Answer Key"). No all-caps except column headers.

## Layout & components
- 4 dp spacing grid; screen padding 20 dp; section spacing 28 dp.
- **Lists over cards.** Results and exams read like a register: rows separated by hairlines,
  roll on the left, score right-aligned. Use cards only to group a block (e.g. the summary).
- **Buttons:** primary is a solid ink button with white text and 6 dp radius, at most one per screen.
  Secondary is a text or outlined button with a hairline border. No pastel tonal buttons, and no
  extended FAB. The main action sits in a bottom bar.
- **App bar:** flat, paper-coloured, serif title, hairline under it on scroll.
- **Inputs:** outlined, 8 dp radius, label above the field for long forms.
- **Status:** a small glyph plus a word ("✓ 32 correct"). Never a cluster of coloured pills.
- **Answer bubbles** (key editor, review): drawn like the printed sheet: thin ink outline,
  filled solid ink when chosen; outcome colours only on review screens.
- **Empty states:** one serif line, one sentence of help, one action, left-aligned. Optionally a
  small line drawing of an answer sheet in `rule` colour. No big tinted circle icons.
- **Icons:** Material Symbols *Outlined*, weight 300, one size per context (20 dp in lists,
  24 dp in app bar). Never mixed styles.
- **Motion:** short and functional (150–200 ms fades/slides). No bouncy or decorative animation.

## Screens & navigation
```
Exams (register of exams)
 ├─ "New exam" (bottom bar) → Exam setup
 └─ Exam row → Exam
       ├─ Summary: sheets marked · average · highest · lowest (one row of serif numbers)
       ├─ Primary: "Mark sheets" (bottom bar)
       ├─ Secondary: Answer key · Print sheets · Export
       ├─ Results register → Student result
       └─ Overflow: Question analysis · Delete exam
```

| Screen | Key elements |
|---|---|
| Exams | Serif title "Exams". Rows: exam name (serif), class/subject line, right-aligned "38 marked · avg 31/40". Ochre note if key is incomplete. |
| Exam setup | Grouped sections with hairline separators: Details · Sheet · Marking · Answer key. Key grid looks like the printed sheet. |
| Exam | Summary numbers, then the results register sorted by roll by default. |
| Marking (scan) | Plain instructions (3 lines, no icons in tinted boxes); camera / choose photo. |
| Check & save | Flattened sheet with outcome marks drawn like a teacher's pen (red ✕ / green ✓ ring); score in serif at top; flagged rows listed below with "Check" label. |
| Student result | Roll + name (serif), score, answer table: Q · Marked · Key · ✓/✕. |
| Question analysis | Simple bar rows in ink; red-pen highlight for questions most students got wrong. (Item analysis is Version 2 in FEATURES.md.) |

Screens that FEATURES.md requires and that the map above doesn't yet cover. Each follows the
same rules:
- **Sheet generator** (V1): inputs on top, a **live preview of the exact A4 sheet** below that
  updates as inputs change, "Max N questions" shown beside the question field, and a Generate
  button disabled until the input is valid.
- **Scan** (V1): live camera with a sheet outline and auto-capture, plus "Choose photo" and
  "Import PDF". Quality problems (blur, cut-off corners, glare) show one plain sentence and a
  Retake button.
- **Set code** (V1): the detected set (A–D) is shown beside the roll on Check & save.
- **Batch mode** (V2): a quiet running counter ("12 marked") in the scan view.
- **Other printed sheets** (V2): page corners, then place the bubbles. The picture of the sheet takes most
  of the screen; two rings per block; green rings are lined up, ochre ones are not, always with a line of text.
- **Classes and student lists** (version not yet assigned): a register per class; a missing-student
  list in the same row style.

## Language & tone
- Use teachers' words: **mark sheets**, **answer key**, **roll**, **marks**, **class**, **section**.
  Avoid "scan results", "AI", "smart" and "magic". The Version 3 class-insights feature gets a
  plain label such as "Class summary in words".
- Short, plain and respectful. Tell them what to do: "Couldn't find the four corner squares. Keep the
  whole sheet in the photo and avoid shadows."
- Numbers over adjectives: "3 answers need checking", not "Some answers may be unclear!".
- English and Bangla interface (FEATURES.md, Version 2) with identical tone.

## Accessibility
- Touch targets ≥ 48 dp; text scales to 200% without clipping.
- Outcomes are always shown by shape and label as well as colour.
- Dark mode follows the system; both themes are equally first-class.
