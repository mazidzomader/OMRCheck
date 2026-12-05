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
| Manual device | real printed sheets on API 24 + API 36 emulators and a real phone | checklist below |

## Synthetic sheets
`test/support/synthetic_sheet.dart` renders a sheet from `SheetLayout` into an image at
a given resolution, fills chosen bubbles (with jitter, partial fills, light erasures), then
applies rotation (incl. 90/180/270°), perspective tilt, a lighting gradient, blur and noise.
Every engine change must keep the full matrix passing.

Accuracy target: **100 %** on clean/moderate synthetic cases; ambiguous cases must be
*flagged*, never silently wrong.

## Manual checklist (per release)
- [ ] Print sheet from app at 100 % on A4; scan under room light, daylight, phone flashlight
- [ ] Sheet rotated 90° and 180° in the photo
- [ ] Partial / light pencil marks, erased answer, two answers in one row
- [ ] Wrong or missing ID bubbles flagged
- [ ] API 24 emulator: app installs, scans from gallery, exports CSV
- [ ] Dark mode, small screen (360 dp), large font scale
