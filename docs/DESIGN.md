# Design

## Goal
Grade printed OMR answer sheets with a phone camera, accurately enough to replace an OMR
machine for schools, coaching centres and admission tests. Works offline, on cheap Android
phones (Android 7.0+), and on iOS, web and desktop.

## Architecture

```
lib/
  main.dart                  App entry, providers
  app.dart                   MaterialApp, theme, routes
  core/                      PURE DART — no Flutter imports
    omr/
      sheet_config.dart      Shape of a sheet (questions, options, ID digits)
      sheet_layout.dart      Exact geometry in mm (single source of truth)
      homography.dart        4-point perspective transform
      image_ops.dart         Grayscale, adaptive threshold, connected components, warp
      marker_detector.dart   Finds the 4 corner markers + resolves orientation
      fill_classifier.dart   Adaptive marked/unmarked decision + confidence
      omr_engine.dart        Pipeline orchestration → ScanResult
      scan_result.dart       Readings per question / ID digit
    grading/
      grader.dart            Score from answers + key + marking scheme
    pdf/
      sheet_pdf.dart         Printable sheet from SheetLayout
  data/
    models/                  Exam, StudentResult (JSON)
    exam_repository.dart     ChangeNotifier + persistence
  ui/
    theme/                   Colors, typography
    screens/                 One file per screen
    widgets/                 Reusable widgets (sheet overlay, answer grid, stat cards)
```

Dependency direction: `ui → data → core`. `core` never imports `ui` or `data`.

## OMR pipeline

1. **Decode** image, apply EXIF orientation, downscale so the long side is ≤ 1600 px.
2. **Grayscale** (luma) into a `Uint8List`.
3. **Adaptive threshold** (Bradley–Roth via integral image, window ≈ 1/8 of short side) →
   binary dark mask. Robust to shadows and uneven light.
4. **Connected components** on the dark mask. Marker candidates: not touching the image
   border, roughly square bounding box, solid (fill ratio ≥ 0.55), plausible size.
5. **Marker selection**: test 4-combinations of the largest candidates; keep convex quads
   with similar marker areas (min/max ≥ 0.4) and the largest enclosed area.
6. **Orientation**: sort the 4 points clockwise; of the 4 cyclic rotations keep those whose
   short/long sides match the A4 portrait shape, then pick the one where the orientation mark
   (solid square right of the top-left marker) is darkest. Handles photos taken sideways or
   upside down.
7. **Homography** from sheet mm → image px; **warp** to a canonical 4 px/mm image (840×1188).
8. **Fill measurement** per bubble: `fill = (paper − inner) / paper` where `inner` is the
   mean luma inside 0.6 r and `paper` is the median luma of a ring at 1.15–1.45 r. Local paper
   reference cancels lighting gradients.
9. **Classification ("AI" layer)**: the threshold is learned per sheet from the distribution
   of all fill scores (Otsu's method). If the distribution is unimodal (blank sheet), a fixed
   prior is used. Per row: blank / single / multiple; a much darker mark beside a faint one is
   read as an erasure. Each reading gets a confidence; low confidence is flagged for review.
10. **Decode ID** digits column by column; **grade** against the key.

The engine returns the warped image plus readings so the UI can draw an overlay and let the
teacher tap a bubble to correct a reading before saving.

### Why classical CV + adaptive statistics instead of a neural network (for now)
Printed-template OMR is a constrained problem: geometry is known exactly, so the hard parts
are page localisation and robust fill decisions under bad lighting. Classical CV with
per-sheet adaptive statistics is deterministic, fast on low-end phones, works offline, adds
no model download, and is easy to test. A TFLite bubble classifier is on the roadmap
(M4) as an optional second opinion for low-confidence bubbles, trained on bubble crops
collected from corrected reviews.

## Data model

```
Exam {
  id, name, createdAt,
  config: SheetConfig,
  answerKey: List<int>      // option index, -1 = not set (question not graded)
  marksPerCorrect: double   // default 1
  negativeMark: double      // default 0 (e.g. 0.25 for admission tests)
}

StudentResult {
  id, examId, studentId, studentName?, scannedAt,
  answers: List<int>        // option index, -1 blank, -2 multiple
  reviewed: bool            // teacher touched it during review
}
```
Scores are **computed** from `answers` + the exam's current key, never stored, so editing a
key regrades everyone instantly.

Persistence: JSON in `shared_preferences` (works on every platform incl. web). Move to
SQLite (drift) if data grows past a few thousand results — see ROADMAP M3.

## Error handling
Engine throws `OmrException` with a user-facing message ("Could not find all four corner
squares — keep the whole sheet in frame"). The UI shows it with a retake button. No silent
failures: unreadable rows are flagged, never guessed.
