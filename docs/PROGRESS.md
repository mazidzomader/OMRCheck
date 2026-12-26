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
- [x] Live camera (`CameraScanScreen`): finds the four corner squares about 5 times a second, outlines
      the sheet and takes the photo once it has been held steady. Corners only count when their size and the
      orientation mark fit one sheet, so a second sheet or things on the desk don't confuse it. Shutter
      button and phone-camera fallback. Verified on the API 36 emulator with a sheet in the camera's virtual
      scene; **a real phone and real paper are still untested**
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
- [x] On the emulator (API 36): 20 filled sheets with four set codes imported from one PDF: all 800
      answers, all set codes and 19 of 20 rolls right; the double mark and the blank roll digit planted in
      it were both held for checking. CSV, Excel, PDF and report cards exported and opened
- [x] First launch and the sample sheet on Android 7 (API 24)
- [ ] Real printed sheet + real phone camera test (needs the user)

### V1 still open
- Test with real printed sheets and a real phone (D1)
- minSdk 26 (C1, awaiting decision)

## Version 2
- [x] Batch mode with a running counter: turn off "Check each sheet before saving". Clear sheets are saved
      at once, doubtful ones go to the review queue; the camera waits for the next sheet by itself
- [x] Item analysis: per set, most missed first or in order, with option counts
- [x] Backup and restore (format 2 adds classes; sheet photos are not included)
- [x] ML mark classifier (TFLite, 104 KB, `assets/models/`): a second opinion on every bubble next to the
      darkness rule; any disagreement is flagged (ADR-023). In tests it catches thin ticks, which the
      darkness rule alone read as blank without a warning. **Trained on drawn bubbles only, never on real
      students' sheets**
- [x] Bangla and English (`lib/l10n/*.arb`). The Bangla **needs a native speaker's review**
- [x] Existing board sheets through a template builder (ADR-024): New exam → Sheet → "Another printed
      sheet…", or Settings → "Other printed sheets". On the emulator, a sheet set up by hand read 5 of 5
      filled sheets perfectly. **Tested with a drawn board-style sheet only, not a real board's form**

## Version 3
- [ ] Handwriting reading (name and ID), on-device model
- [ ] Desktop polish (incl. drag-and-drop for images and PDFs)
- [x] Smart insights: "Class summary in words", from fixed rules in `insights.dart` (needs 5 sheets)

## In FEATURES.md §3 but not yet assigned to a version
All built 2026-12-23. The user can still place them in V1/V2/V3:
- [x] Review queue: sheets waiting for a check don't count in results or exports (§3.5)
- [x] Classes and student lists; import from CSV or Excel (.xlsx, not the old .xls); missing students (§3.6)
- [x] Class summary: average, highest, lowest, pass rate (§3.7)
- [x] Score distribution chart (§3.7)
- [x] Excel export; report card PDF, one page per student (§3.7)
- [x] Light and dark themes in "Ink & Paper" (ADR-008, §3.8)
- [x] Onboarding with a sample sheet (§3.8)
- [x] App lock: PIN, plus fingerprint or face when the phone has it (§3.8). Biometric unlock not tried yet
- [x] Low-end device mode: smaller working image, slower live detection, fewer photos kept (§3.8)

## Conflicts between the spec and the current project (need the user's decision)
| # | FEATURES.md | Current state |
|---|---|---|
| C1 | Min Android 8.0 / API 26 | `minSdk = 24`; emulators are API 24 and 36, none at API 26 |
| C2 | Android first, desktop later | Project also scaffolded for iOS, web, macOS, Linux |
| C3 | Corner detection with OpenCV | Pure-Dart computer vision (`package:image`), no OpenCV (ADR-004) |
| C6 | "Nothing is built that is not listed" | "How it works" screen is not in the spec |

## Open decisions (FEATURES.md §6)
- D1. Confirm question and option limits after a print test (needs the user's printer and phone).
- D2. Version 1: own generated sheets only, or existing board sheets too? (Template builder is planned for V2.)
- D3. Final grading scale and pass mark defaults.

## Known issues / notes
- Release size (2026-12-23, split per ABI): 30 MB arm64, 27 MB armv7, 34 MB x86_64.
- **`flutter build apk --release` fails on this machine:** Android lint crashes on `image_picker_android`
  under JDK 17 (`List.removeLast` needs JDK 21). Workaround in SETUP.md. Release is still signed with the debug key.
- The template builder expects round bubbles in straight, even rows, options across and roll digits down.
- `pdf` built-in font has no bullet glyph, so bullets are drawn as shapes in `sheet_pdf.dart`.
- **Fixed 2026-12-23, data loss:** saving an exam or its answer key again deleted all its results from the
  database (`INSERT OR REPLACE` plus `ON DELETE CASCADE`), noticed only after a restart. Regression test in
  `sqlite_store_test.dart`. It may explain the exam that went missing on 2026-12-05, but that isn't proven.
- The `pdf` package can't shape Bangla, so Bangla text is drawn as images in PDFs (ADR-019).
- Windows Developer Mode was found off on 2026-12-23. Android builds work without it if `FLUTTER_WINDOWS=false`
  and `FLUTTER_LINUX=false` are set and `--no-pub` is used.

## Session log
| Date | Summary |
|---|---|
| 2026-12-26 | Pushed the 2026-12-23 work to GitHub; new README with banner, demo GIF, badges and screenshots (`docs/images/`, taken from the release build with made-up names). Built the 1.0.0 release APKs, 112 tests green. No app code changed. |
| 2026-12-23 | "Do as much as possible" session. Ink & Paper redesign; English and Bangla; batch mode; review queue; classes with import and missing students; Excel export, report cards; class summary in words; onboarding; app lock; low-end mode; schema v2 with sheet photos; ML mark classifier; template builder for other printed sheets (schema v3, backup format 3). Fixed the data-loss bug, item analysis mixing sets, negative scores in CSV, and corners joined across two sheets. Verified on API 36 and API 24 emulators. |
| 2026-12-05 | Results moved to a SQLite database (`sqflite`) with automatic migration; backup/restore via a `.omrcheck` file (Replace or Add). 47 tests green; on the emulator, restart persistence, restore and share-sheet export all verified. |
| 2026-12-05 | Live camera scan with auto corner detection and auto-capture (`live_detector.dart` + `camera_scan_screen.dart`); 44 tests green, debug APK builds. Not verified on device. During emulator tapping the test exam was deleted (stored data shows no exams; no crash in the log); cause not found yet. Needs investigating. |
| 2026-12-05 | Docs brought up to date with the V1 build; branched and pushed to GitHub. |
| 2026-12-05 | Version 1 build (1.5 h): sheet generator to spec (optional title/name/date, set code A–D, 100-question cap, disabled Create, live preview, saved layout template); set code reading; quality check (blur/glare/cut-off) with Retake; PDF import; multiple keys per set, accepted answers, cancelled questions, sections, grade and pass/fail; pass rate; PDF results export. Added `file_picker`. 40 tests green (incl. loading pre-cap exams over 100 questions), round trip 5/5. Not done: live camera auto-capture, database, minSdk 26. |
| 2026-12-05 | Docs only: saved the user's spec as `docs/FEATURES.md` (source of truth); realigned CLAUDE.md, PROGRESS, ROADMAP, DECISIONS, DESIGN, SHEET_SPEC, TESTING, SETUP, UI_GUIDE and README to it; listed conflicts C1–C6. No code changed. |
| 2026-12-05 | Opened the API 36 emulator and ran the app (`flutter run`). No code changed. |
| 2026-12-05 | Docs only: UI guide rewritten as v2 "Ink & Paper" for teachers; ADR-008; CLAUDE.md working rules. No code changed. |
| 2026-12-05 | Installed Flutter + Android images/AVDs, scaffolded project, wrote docs. Built engine (tests + real-PDF round trip), data layer and MVP screens; migrated to `material_ui`; fixed UTF-8 corruption and UI bugs found on the emulator. |
