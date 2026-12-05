# Progress

Status legend: `[x]` done · `[~]` in progress · `[ ]` todo · `[!]` blocked

## Milestone 0 — Environment ✔
- [x] Flutter SDK 3.50.2 installed at `C:\src\flutter`, added to user PATH
- [x] Android toolchain verified (`flutter doctor`), licenses accepted
- [x] Project scaffolded (`omr_check`, org `com.omrcheck`; android/ios/web/windows/macos/linux)
- [x] Android `minSdk = 24` pinned, camera permission + optional camera feature in manifest
- [x] Dependencies: image, pdf, printing, image_picker, camera, shared_preferences, share_plus, provider, path_provider, material_ui
- [x] Emulator images API 24 (google_apis) + API 36 (google_apis_playstore) installed
- [x] AVDs `OMR_API24_Min`, `OMR_API36_Dev` created (virtual-scene camera); API 36 boot-tested
- [x] Android debug build (first Gradle build ≈ 13 min, incremental ≈ 1 min)
- [x] App installs and launches on `OMR_API24_Min` (Android 7.0) and `OMR_API36_Dev` (Android 16)

## Milestone 1 — OMR engine (pure Dart) ✔
- [x] `SheetConfig`, `SheetLayout` (markers, orientation mark, ID grid, columns, hit-testing)
- [x] Homography solver + perspective warp
- [x] Adaptive threshold + connected components marker detection
- [x] Orientation resolution (0/90/180/270°)
- [x] Bubble fill measurement (inner mean vs. local paper ring)
- [x] Adaptive fill classifier (Otsu split, midpoint threshold, confidence, erasure handling)
- [x] Student ID decoding, grading with negative marking
- [x] Synthetic sheet generator + 16 engine tests green
- [x] Real-PDF print→scan round trip (`tool/sheet_roundtrip.dart` + `tool/fill_and_photograph.py`): 5/5 photos perfect, ~0.5 s each

## Milestone 2 — App MVP ✔ (pending on-device verification)
- [x] Theme (Material 3 via `material_ui`, light/dark, StatusColors extension)
- [x] Models + JSON repository (shared_preferences), regrade-on-key-change
- [x] Home, Exam editor (layout, marking, key grid, scan master sheet)
- [x] Printable sheet PDF preview / print / share
- [x] Scan flow (camera/gallery → isolate → review), retry on failure
- [x] Review screen: overlay, tap-to-correct, flagged rows, duplicate-roll check, save & scan next
- [x] Results list (sort/search), result detail with edits, question analysis, CSV export
- [x] Data + widget tests green (23 tests total)
- [x] On-emulator end-to-end (API 36): create exam → scan master sheet for key (75/80, 5 blanks flagged correctly) → scan student sheet via system photo picker → 75/75, roll 25021640 → saved, persisted across reinstall
- [ ] Manual pass with a **real printed sheet and real phone camera** (`docs/TESTING.md` checklist) — needs the user's printer/phone
- [ ] Full scan flow on API 24 (only launch verified there so far)

## Milestone 3 — Product polish (next up, in order; start each only when the user asks)
0. [ ] **Design refresh to UI guide v2 "Ink & Paper"** (ADR-008). The current UI still uses the v1
   look (teal seed colour, tinted pills, circle-icon empty states, extended FAB, card stacks) and
   does not meet the new guide. Needs: theme tokens, bundled fonts, register-style lists, copy
   changes ("Mark sheets" etc.).
1. [ ] Live camera viewfinder with real-time marker detection + auto-capture (`camera` package)
2. [ ] Bangla localisation (bn) + English
3. [ ] App icon, splash, onboarding
4. [ ] Multiple question sets (set-code bubbles)
5. [ ] PDF result report + per-student slips
6. [ ] SQLite (drift) storage + backup/restore
See `docs/ROADMAP.md` for M4/M5.

## Known issues / notes
- Fixed during emulator testing: red-tinted sheet in review (1-channel JPEG encode), truncated stat tiles on phones, "1 digits" copy.
- Debug APK is ~180 MB (debug JIT, all ABIs); release `--split-per-abi` builds will be far smaller — measure in M5.
- `pdf` built-in font has no bullet glyph — bullets are drawn as shapes in `sheet_pdf.dart`.
- Bangla text in the PDF will need an embedded font (Noto Sans Bengali) when localisation lands.

## Session log
| Date | Summary |
|---|---|
| 2026-12-05 | Docs only: UI guide rewritten as v2 "Ink & Paper" for teachers (anti-slop rules, palette, type, tone); ADR-008; CLAUDE.md working rules ("do only what the user asks"). No code changed. |
| 2026-12-05 | Installed Flutter + Android images/AVDs, scaffolded project, pinned minSdk 24, wrote docs. Built full engine (tests + real-PDF round trip), data layer, all MVP screens; migrated to `material_ui`; fixed UTF-8 corruption from PowerShell edits and a dropdown overflow found by widget test. |
