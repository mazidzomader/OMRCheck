<div align="center">

# OMRCheck

**Mark OMR answer sheets with the phone in your pocket.**

An on-device app for teachers. Print your own answer sheets, photograph the filled ones,
and get every student's marks in seconds. No OMR machine, no hand checking, no internet.

Flutter · Android 8.0 and up · Desktop later

</div>

---

## Why

In many schools, OMR sheets are still checked by an expensive dedicated machine or, more often, by
hand. Both are slow and both make mistakes. Almost every teacher already carries an Android phone.
OMRCheck turns that phone into a careful, consistent marker that works anywhere, even in a
classroom with no signal.

## What it does

| | |
|---|---|
| **Make the sheet** | Choose the number of questions, options (A–B up to A–E), roll digits, an optional set code (A–D), and optional title, name and date fields. A live preview shows the exact A4 page before you print. Every sheet fits on one page. |
| **Mark the sheets** | Take a photo, choose one from the gallery, or import a PDF with one student per page. Tilt, rotation and uneven light are corrected automatically. Blurred, glare-washed or cut-off photos are caught and you're asked to retake them. |
| **Read every mark** | Filled, empty, lightly marked and erased bubbles; double marks and blanks; the roll number; and the set code, so each student is marked against the right key. |
| **Mark it your way** | Marks per question, negative marking, sections worth different marks, more than one accepted answer, and cancelled questions that give everyone the marks. Score, percentage, grade and pass/fail appear instantly. |
| **Check before saving** | The sheet appears with each answer marked right or wrong and the correct answer shown. Anything unclear is highlighted. Tap a bubble to correct it, and the score updates on the spot. |
| **Keep the results** | Results stay on the phone. Fix the answer key later and every saved sheet is re-marked without rescanning. You're warned about duplicate roll numbers. Export to CSV (Excel, Google Sheets) or a printable PDF. |

## Private by design

- **Fully on-device.** Photos and PDFs are processed on the phone. Nothing is uploaded.
- **Offline first.** Every feature works without internet.
- **No account.** Open the app and start marking.

## How it reads a sheet

```
photo / PDF page
   │
   ├─ find the four corner squares and the orientation mark
   ├─ flatten the page (perspective + rotation) using the sheet's saved layout
   ├─ check quality: corners present, bubble outlines sharp, no glare
   ├─ measure every bubble against the paper around it (shadows don't count as marks)
   └─ decide filled / empty per sheet, flagging anything uncertain for the teacher
```

The printable sheet and the scanner share one layout definition, so a sheet printed by the app is
always readable by the app. Unclear marks are never guessed silently; they are shown to the
teacher.

## Status

Version 1 is largely built. The status of every feature is tracked in
[`docs/PROGRESS.md`](docs/PROGRESS.md).

| Version | Focus |
|---|---|
| **1 — MVP** | Sheet generator, camera / gallery / PDF scan, roll and set-code reading, marking scheme, review and correction, CSV and PDF export. Still to come: live camera with auto-capture. |
| **2** | Batch mode, item analysis, backup and restore, an on-device mark classifier, Bangla interface, support for existing board sheets. |
| **3** | Handwriting reading, desktop polish, plain-language class summaries — all on-device. |

The full product spec is [`docs/FEATURES.md`](docs/FEATURES.md).

## Getting started

Requirements: Flutter (stable), Android SDK, JDK 17.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Build a release APK:

```powershell
flutter build apk --release --split-per-abi
```

**Printing tip:** print sheets at 100% ("actual size") on plain white A4. Students should fill
bubbles completely with a black or blue pen or a dark pencil.

## Project layout

```
lib/
  core/      OMR engine, grading and sheet PDF — pure Dart, runs in a background isolate
  data/      exams, results, statistics, CSV and PDF export
  ui/        screens, widgets and theme
test/        engine tests on synthetic photos, grading, data and UI tests
tool/        print → fill → photograph → scan round-trip check
docs/        spec, progress, design, sheet geometry, UI guide, decisions
```

## Documentation

| | |
|---|---|
| [FEATURES](docs/FEATURES.md) | Product spec and release plan |
| [PROGRESS](docs/PROGRESS.md) | What is done, partial and still open |
| [DESIGN](docs/DESIGN.md) | Architecture and the reading pipeline |
| [SHEET_SPEC](docs/SHEET_SPEC.md) | Exact printed-sheet geometry |
| [UI_GUIDE](docs/UI_GUIDE.md) | Visual identity: "Ink & Paper" |
| [DECISIONS](docs/DECISIONS.md) | Architecture decision records |
| [TESTING](docs/TESTING.md) | Test strategy and checklists |
| [SETUP](docs/SETUP.md) | Toolchain and emulators |

The project is built and maintained with an AI coding agent; its working guide is
[`CLAUDE.md`](CLAUDE.md).
