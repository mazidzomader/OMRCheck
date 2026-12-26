# Testing

## Commands
```powershell
flutter analyze
flutter test                         # everything
flutter test test/core               # engine only
```

## Layers
| Layer | What | Where |
|---|---|---|
| Engine unit | homography, threshold, components, classifier, grader | `test/core/` |
| Engine end-to-end | synthetic sheet → `OmrEngine.process` → exact answers | `test/core/omr_engine_test.dart` |
| Data | JSON round-trip, regrading on key change | `test/data/` |
| Widget | key screens render, tap-to-correct updates score | `test/ui/` |
| Real-PDF round trip | real sheet PDF → rendered, filled, "photographed" → engine | `tool/sheet_roundtrip.dart`, `tool/fill_and_photograph.py` |
| Manual device | real printed sheets on emulators and a real phone | checklist below |

The UI tests load the bundled fonts and run the main screens at 360 dp in both languages, at normal and
200% text; an overflow fails them. `test/ui/theme_test.dart` checks text contrast in both themes.

## Live camera on the emulator
The virtual scene can show a sheet on its wall. While the camera screen is open:
```powershell
adb emu virtualscene-image wall C:\path\to\filled_sheet.png
```
Run it again with another image to act as the next sheet, and without a path to restore the scene.

## Mark classifier and other printed sheets
- `test/data/mark_model_test.dart` runs the real model on the PC, using the library in the plugin package.
- `python tool/train_mark_model.py` retrains it (needs TensorFlow); run all tests afterwards.
- `test/fixtures/board/` holds photos of a board-style sheet drawn by `tool/make_board_sheet.py`;
  `sheet_builder_test.dart` builds a template from the blank one and reads the filled ones.
- Still needed: a real board sheet, printed and photographed with a real phone.

## Synthetic sheets
`test/support/synthetic_sheet.dart` renders a sheet from `SheetLayout` into an image at
a given resolution, fills chosen bubbles (with jitter, partial fills, light erasures), then
applies rotation (incl. 90/180/270°), perspective tilt, a lighting gradient, blur and noise.
Every engine change must keep the full matrix passing.

Also covered: set code reading (with and without an ID block, unfilled set → unknown), blur
rejection by the quality check, the 100-question one-page cap for every setting, the set row not
overlapping other bubbles, and the saved layout template's JSON round trip. Grading tests cover
set keys, several accepted answers, cancelled questions, section weights, grades and pass/fail.

Accuracy target: **100 %** on clean/moderate synthetic cases; ambiguous cases must be
*flagged*, never silently wrong.

## Print prototype test (FEATURES.md §3.1, open decision D1)
Required before the sheet limits are fixed. It needs the user's printer and phone.
- [ ] Print the maximum layouts (100 questions × 5 options, 10 ID digits, set code) at 100% on A4
- [ ] Every element sits inside the margin; nothing is clipped by the printer
- [ ] Fill and scan each layout with a real phone camera; all bubbles read correctly
- [ ] Record the confirmed limits in FEATURES.md (by the user) and SHEET_SPEC.md

## Manual checklist (per release)
- [ ] Print sheet from app at 100 % on A4; scan under room light, daylight, phone flashlight
- [ ] Sheet rotated 90° and 180° in the photo
- [ ] Partial / light pencil marks, erased answer, two answers in one row
- [ ] Wrong or missing ID bubbles flagged
- [ ] Minimum-version emulator (spec: Android 8.0 / API 26; currently only an API 24 emulator
      exists, see PROGRESS C1): app installs, scans from gallery, exports CSV
- [ ] Old / low-end phone behaviour (FEATURES.md §3.8 low-end device mode, once built)
- [ ] Dark mode, small screen (360 dp), large font scale
