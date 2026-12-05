# Architecture Decision Records

Append new decisions at the bottom. Never rewrite an accepted one — supersede it.

## ADR-001 — Flutter for all platforms
**Status:** accepted (2026-12-05)
One codebase for Android (primary), iOS, web and desktop.

## ADR-002 — Android minSdk 24 (Android 7.0)
**Status:** accepted (2026-12-05)
The lowest version Flutter 3.50 supports (`FlutterExtension.minSdkVersion = 24`). Covers
virtually all phones in active use. Pinned explicitly in `android/app/build.gradle.kts` so a
Flutter upgrade can't silently raise it. Test on the `OMR_API24_Min` emulator.

## ADR-003 — Own printed sheet format with corner markers
**Status:** accepted (2026-12-05)
The app prints its own sheets with 4 solid corner squares and an orientation mark. Known
geometry makes reading reliable on phone photos. Third-party layouts come later via a
template editor (M4).

## ADR-004 — Pure-Dart engine using `package:image`
**Status:** accepted (2026-12-05)
No OpenCV/native dependency: runs on every platform including web, no ABI/size issues, fully
unit-testable. Performance is adequate at ≤ 1600 px (sampling only, no full-res filters).
Revisit (opencv_dart) only if live-preview detection needs it.

## ADR-005 — Adaptive statistical classifier before neural nets
**Status:** accepted (2026-12-05)
Per-sheet Otsu threshold on fill scores + confidence + human review. See DESIGN.md. A TFLite
model is planned as an optional second opinion (M4).

## ADR-006 — Scores computed, not stored
**Status:** accepted (2026-12-05)
Results store raw answers; scores are derived from the current key so key fixes regrade all.

## ADR-008 — "Ink & Paper" visual identity for teachers
**Status:** accepted (2026-12-05). Supersedes the visual style in UI guide v1.
The app targets teachers and must look classy and deliberate, not generic or AI-generated.
It uses a paper/ink palette with a red-pen accent, Source Serif 4 + IBM Plex Sans (bundled,
offline), hairlines instead of shadows, register-style lists instead of card stacks, and no
gradients, emoji, sparkle icons or "AI" wording in the UI. Full spec: `docs/UI_GUIDE.md`.

## ADR-007 — shared_preferences JSON storage for MVP
**Status:** accepted (2026-12-05)
Works on all platforms incl. web with zero setup. Migrate to drift/SQLite in M3.
