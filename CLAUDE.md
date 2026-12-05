# OMRCheck — Agent Guide

OMRCheck is a Flutter app that grades OMR (bubble) answer sheets using a phone camera,
replacing dedicated OMR machines and hand checking. The agent (Claude) builds and maintains
the whole project. Read this file first, then the docs it points to.

## Working rules (from the user)
- **Do only what the user asks.** No extra features, refactors, fixes or "while I'm here" changes.
  If something else looks worth doing, mention it and wait for approval.
- The product must look **classy, made for teachers, and never like AI slop**. `docs/UI_GUIDE.md`
  (v2 "Ink & Paper") is binding for every UI change.

## Start-of-session checklist
1. Read `docs/PROGRESS.md` — what is done, what is in progress, what is next.
2. Skim `docs/DECISIONS.md` before changing anything architectural.
3. Pick the top unchecked item in `docs/PROGRESS.md` → "Next up" unless the user asks otherwise.
4. Before ending a session: update `docs/PROGRESS.md` (move items, add a session log line),
   and record any new architectural choice in `docs/DECISIONS.md`.

## Docs map
| File | Purpose |
|---|---|
| `docs/PROGRESS.md` | Task board + session log. Single source of truth for status. |
| `docs/DESIGN.md` | Architecture, module boundaries, data model, OMR pipeline. |
| `docs/SHEET_SPEC.md` | Exact printed-sheet geometry. Changing it breaks old printed sheets. |
| `docs/UI_GUIDE.md` | Visual identity (Ink & Paper), anti-slop rules, screens, tone. Binding. |
| `docs/ROADMAP.md` | Milestones from MVP to full product. |
| `docs/DECISIONS.md` | Architecture decision records (ADR log). |
| `docs/TESTING.md` | Test strategy, how to run tests, accuracy targets. |
| `docs/SETUP.md` | Toolchain, emulators, build/run commands on this machine. |

## Environment (this machine)
- Flutter SDK: `C:\src\flutter` (stable 3.50.2, Dart 3.14.2). On user PATH; in a fresh shell
  you may need `$env:Path += ';C:\src\flutter\bin'`.
- Android SDK: `%LOCALAPPDATA%\Android\Sdk`. JDK 17 (Temurin) via `JAVA_HOME`.
- `sdkmanager.bat` splits arguments on `;` — install packages with `--package_file=<file>`.
- Windows Developer Mode must be ON for plugin builds (symlinks).
- Emulators: `OMR_API24_Min` (Android 7.0, minimum supported) and `OMR_API36_Dev` (Android 16, daily dev).

## Commands
```powershell
flutter pub get
flutter analyze                 # must be clean before committing
flutter test                    # unit + synthetic-sheet engine tests
flutter emulators --launch OMR_API36_Dev
flutter run -d emulator-5554
flutter build apk --release     # split per ABI: --split-per-abi
```

## Code rules
- `lib/core/` is pure Dart (no `package:flutter` imports) so the OMR engine runs in isolates
  and is testable with plain `flutter test`. Keep it that way.
- Sheet geometry lives only in `lib/core/omr/sheet_layout.dart`. The PDF generator and scanner
  both read it — never hard-code bubble positions anywhere else.
- Heavy image work runs off the UI thread (`compute` / `Isolate.run`).
- Android `minSdk = 24` is pinned in `android/app/build.gradle.kts` for device coverage. Don't
  add a plugin that requires a higher minSdk without recording a decision.
- Material 3 widgets, styled per `docs/UI_GUIDE.md` (Ink & Paper tokens, Source Serif 4 +
  IBM Plex Sans bundled as assets). Light + dark. No hard-coded colours outside `lib/ui/theme/`.
- Every engine change needs a synthetic-sheet test (see `docs/TESTING.md`).
- Commit only when the user asks; branch off `main` first.
