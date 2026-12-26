# Design

## Goal
Per `docs/FEATURES.md`: an on-device app for teachers that checks OMR answer sheets from the
phone camera, a photo or a PDF, and generates printable OMR sheets. Fully on-device and offline.
Android first (min Android 8.0 / API 26), desktop later.

> **This document describes the architecture as currently built.** Where it differs from
> FEATURES.md, FEATURES.md wins. Known gaps:
> - Detection is pure Dart (`package:image`); the spec names OpenCV (PROGRESS C3).
> - Since the V1 build: keys are bitmasks with one key per set (ADR-010), exams store their sheet
>   template (ADR-011), and the marking scheme has sections, grade bands and a pass mark. The data
>   model below shows the older shape; see `lib/data/models/exam.dart` for the current one.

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
      mark_classifier.dart   Interface for the ML second opinion; combining the two readings
      page_aligner.dart      Finds sheets without corner squares by their printing
      sheet_builder.dart     Template builder: blocks, snapping, layout
      omr_engine.dart        Pipeline orchestration → ScanResult
      scan_result.dart       Readings per question / ID digit
    grading/
      grader.dart            Score from answers + key + marking scheme
    pdf/
      sheet_pdf.dart         Printable sheet from SheetLayout
      pdf_text.dart          Fonts, and images for text the PDF library can't shape
  l10n/                      English and Bangla strings
  data/
    models/                  Exam, StudentResult (JSON)
    exam_repository.dart     ChangeNotifier over the store; pending rule, duplicates, missing students
    stores.dart              SQLite and in-memory stores
    marking.dart             Batch mode: save at once or hold for checking
    insights.dart            Rules behind the class summary in words
    results_table.dart       Tables shared by the CSV and Excel exports
    files/                   .xlsx reader/writer, class list import
    mark_model.dart          Runs the TFLite model; entry point for reading a sheet off the UI thread
    app_settings.dart, app_lock.dart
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
   with similar marker areas (min/max ≥ 0.4), then the one whose square sizes and orientation
   mark fit the sheet's geometry best (ADR-022).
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
no model download, and is easy to test. A small on-device TFLite classifier (filled / empty /
erased) now checks every bubble as a second opinion (ADR-023).

### Sheets the app didn't print
There are no corner squares to look for, so steps 3–6 are replaced (`page_aligner.dart`, ADR-024).
The template holds a picture of the blank sheet. The page is roughly placed by the paper's outline,
the photo's edges, or the area covered by print, in all four turns. Then patches of the photo are
matched to the blank sheet in ever finer steps, and one homography is fitted through them. What is
printed inside a bubble is measured on the blank sheet and subtracted. `sheet_builder.dart` holds the
builder's logic: bubble blocks and snapping them to the printed circles.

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

Persistence: SQLite via `sqflite` (ADR-014), behind the `ResultStore` interface
(`lib/data/stores.dart`; `MemoryStore` for tests). Backup/restore uses the `.omrcheck` file format
(ADR-015, `lib/data/backup.dart`, `lib/ui/backup_flow.dart`).

## Error handling
Engine throws `OmrException` with a user-facing message ("Could not find all four corner
squares — keep the whole sheet in frame"). The UI shows it with a retake button. No silent
failures: unreadable rows are flagged, never guessed. Quality problems (cut-off corners, blur,
glare; ADR-013) use their own error codes so the UI offers "Retake". A PDF import lists the pages
it couldn't read and lets the teacher check the rest.
