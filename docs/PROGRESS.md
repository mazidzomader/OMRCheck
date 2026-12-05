# Progress

Tracks every feature in `docs/FEATURES.md` against the current code.
Legend: `[x]` done · `[~]` partial (built, but not yet to spec) · `[ ]` missing · `[!]` blocked

Nothing here is started without the user asking (CLAUDE.md working rules).

## Environment
- [x] Flutter 3.50.2 at `C:\src\flutter`; Android toolchain verified; licences accepted
- [x] Project scaffolded (`omr_check`, org `com.omrcheck`)
- [x] Emulators `OMR_API24_Min` (Android 7.0) and `OMR_API36_Dev` (Android 16); app runs on both
- [!] Spec minimum is Android 8.0 (API 26). Code is pinned to API 24 and there is no API 26 emulator (Conflict C1)

## Version 1 (MVP), per FEATURES.md §5

### Sheet generator with the one-page limit (§3.1)
- [x] Single A4 portrait page; hard cap of 100 questions in every configuration
- [x] Exam title optional; options 2–5; roll/ID digits 0–10; set code A–D; optional Name and Date fields
- [x] Max recalculated whenever options, ID digits or set code change; over the cap shows
      "At most N questions fit on one A4 page with these settings" and the Create button is disabled
- [x] Live preview of the exact sheet (renders the same PDF that prints), updates as inputs change
- [x] Layout template (bubble positions, markers) saved with each exam; the scanner reads it
- [x] Printable PDF generated on the device; corner markers and blank margin; share/print via system sheet
- [!] Limits must be confirmed with a printed prototype (Open decision D1)

### Camera, gallery and PDF scan (§3.2)
- [~] Live camera (`CameraScanScreen`): finds the four corner squares in the live feed about 5 times a
      second, outlines the sheet, and takes the photo by itself once the sheet has been held steady
      (`SteadyTracker`, 4 steady detections). Shutter button for manual capture; falls back to the
      phone's camera app if the live camera can't start. Unit-tested; **not yet verified on a device**
- [x] Gallery import
- [x] PDF import: each page rendered on the device (150 dpi) and read as one student; unreadable
      pages are listed by page number; the teacher checks each page in turn ("page 2 of 5")
- [x] Perspective, skew and lighting correction
- [x] Quality check: cut-off corners (markers not found), blur and glare (printed bubble outlines
      not visible) are rejected with a plain message and a Retake button

### Bubble, roll/ID and set code reading (§3.3)
- [x] Filled / empty / erased / lightly marked, multiple-mark and blank detection
- [x] Roll/ID reading from the bubble grid
- [x] Set code reading; the matching set's key is applied; unreadable set must be chosen before saving
- [x] OMRCheck-generated sheets supported

### Answer key and marking scheme (§3.4)
- [x] Answer key entry; scan a master sheet to create the key (fills the set read from the master)
- [x] Multiple keys, one per set (A–D)
- [x] Marks per correct, negative marking, section weights (question ranges with their own marks)
- [x] Multiple accepted answers per question; cancelled question gives everyone full marks
- [x] Instant score, percentage, grade and pass/fail. Grade bands and pass mark use provisional
      defaults (A+ 80 … D 33, F below; pass 33%) until open decision D3 is settled; pass mark is editable

### Annotated result and manual override (§3.5)
- [x] Annotated image (correct, wrong, correct answer(s) shown, set code)
- [x] Manual override with live score, grade and pass/fail update

### Local storage, CSV and PDF export
- [x] Local database: SQLite (`sqflite`), one row per exam and per result, so a single unreadable
      record can't wipe the others. Data from earlier versions moves into the database on first launch
- [x] Backup and restore (requested by the user; FEATURES.md lists it for V2): "Back up data" writes every
      exam, key and result to one `.omrcheck` file and opens the share sheet (Drive, Gmail, Files…);
      "Restore from backup" reads it back with **Replace** or **Add** (merge). Verified on the emulator:
      export via share sheet, restore with Add, data kept after restarting the app
- [x] Re-grade after a key change without rescanning; duplicate roll warning
- [x] CSV export (now with set, grade and result columns, one KEY row per set)
- [x] PDF export of results (summary + one row per student)

### Verification
- [x] 40 automated tests (engine incl. set code, blur rejection, one-page cap, template round trip;
      grading incl. sets, accepted answers, cancelled, sections, grades; widget test for the disabled
      Create button)
- [x] Real-PDF print→fill→photo round trip: 5/5 photos read perfectly with the quality check on
- [~] On emulator (API 36): an existing exam migrated correctly (key 75/80, score 75), the live preview
      updates when the set code and date are turned on, and 150 questions shows the limit message and
      disables Create. Not yet tried on the emulator: PDF import, scanning a set-code sheet, PDF export
- [ ] Real printed sheet + real phone camera test (needs the user)

### V1 still open
- Verify the live camera auto-capture on the emulator and a real phone (§3.2)
- minSdk 26 (C1, awaiting decision)

## Version 2
- [ ] Batch mode with a running counter
- [~] Item analysis: a "Question analysis" screen exists (built ahead of plan, Conflict C6)
- [x] Backup and restore (built early at the user's request, see V1 storage)
- [ ] ML mark classifier (TFLite)
- [ ] Bangla and English localisation
- [ ] Existing board sheets through a template builder

## Version 3
- [ ] Handwriting reading (name and ID), on-device model
- [ ] Desktop polish (incl. drag-and-drop for images and PDFs)
- [ ] Smart insights: plain-language class performance, on-device

## In FEATURES.md §3 but not yet assigned to a version
Needs the user to place each item in V1/V2/V3:
- [ ] Review queue for low-confidence or ambiguous sheets (§3.5); low-confidence rows are already flagged per sheet
- [ ] Classes, exams and student lists; roster import from CSV/Excel; missing-student list (§3.6)
- [x] Class summary: average, highest, lowest, pass rate (§3.7)
- [~] Score distribution chart: exists inside the Question analysis screen (§3.7)
- [ ] Excel export; per-student report card PDF (§3.7)
- [~] Light and dark themes: both exist, but in the v1 look, not "Ink & Paper" (§3.8)
- [ ] Onboarding with a sample sheet (§3.8)
- [ ] Optional app lock (PIN or biometric) (§3.8)
- [ ] Low-end device mode for old phones and Android 8.0 (§3.8)
- [ ] Design refresh to UI guide v2 "Ink & Paper" (ADR-008). It isn't a spec feature but is required by
      the user's design rule; the current UI still has the v1 teal look.

## Conflicts between the spec and the current project (need the user's decision)
| # | FEATURES.md | Current state |
|---|---|---|
| C1 | Min Android 8.0 / API 26 | `minSdk = 24`; emulators are API 24 and 36, none at API 26 |
| C2 | Android first, desktop later | Project also scaffolded for iOS, web, macOS, Linux |
| C3 | Corner detection with OpenCV | Pure-Dart computer vision (`package:image`), no OpenCV (ADR-004) |
| C6 | "Nothing is built that is not listed" | Built outside the spec/plan: "How it works" screen; Question analysis ahead of V2; unused `camera` dependency |

## Open decisions (FEATURES.md §6)
- D1. Confirm question and option limits after a print test (needs the user's printer and phone).
- D2. Version 1: own generated sheets only, or existing board sheets too? (Template builder is planned for V2.)
- D3. Final grading scale and pass mark defaults.

## Known issues / notes
- Debug APK is ~180 MB (debug JIT, all ABIs). Release `--split-per-abi` builds will be far smaller; not yet measured.
- `pdf` built-in font has no bullet glyph, so bullets are drawn as shapes in `sheet_pdf.dart`.
- Bangla text in PDFs will need an embedded font (Noto Sans/Serif Bengali).

## Session log
| Date | Summary |
|---|---|
| 2026-12-05 | Results moved to a SQLite database (`sqflite`) with automatic migration; backup/restore via a `.omrcheck` file (Replace or Add). 47 tests green; on the emulator, restart persistence, restore and share-sheet export all verified. |
| 2026-12-05 | Live camera scan with auto corner detection and auto-capture (`live_detector.dart` + `camera_scan_screen.dart`); 44 tests green, debug APK builds. Not verified on device. During emulator tapping the test exam was deleted (stored data shows no exams; no crash in the log); cause not found yet. Needs investigating. |
| 2026-12-05 | Docs brought up to date with the V1 build; branched and pushed to GitHub. |
| 2026-12-05 | Version 1 build (1.5 h): sheet generator to spec (optional title/name/date, set code A–D, 100-question cap, disabled Create, live preview, saved layout template); set code reading; quality check (blur/glare/cut-off) with Retake; PDF import; multiple keys per set, accepted answers, cancelled questions, sections, grade and pass/fail; pass rate; PDF results export. Added `file_picker`. 40 tests green (incl. loading pre-cap exams over 100 questions), round trip 5/5. Not done: live camera auto-capture, database, minSdk 26. |
| 2026-12-05 | Docs only: saved the user's spec as `docs/FEATURES.md` (source of truth); realigned CLAUDE.md, PROGRESS, ROADMAP, DECISIONS, DESIGN, SHEET_SPEC, TESTING, SETUP, UI_GUIDE and README to it; listed conflicts C1–C6. No code changed. |
| 2026-12-05 | Opened the API 36 emulator and ran the app (`flutter run`). No code changed. |
| 2026-12-05 | Docs only: UI guide rewritten as v2 "Ink & Paper" for teachers; ADR-008; CLAUDE.md working rules. No code changed. |
| 2026-12-05 | Installed Flutter + Android images/AVDs, scaffolded project, wrote docs. Built engine (tests + real-PDF round trip), data layer and MVP screens; migrated to `material_ui`; fixed UTF-8 corruption and UI bugs found on the emulator. |
