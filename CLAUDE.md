# OMRCheck — Agent Guide

OMRCheck is an on-device Flutter app for teachers. It checks students' OMR answer sheets from the
phone camera, a photo or a PDF, and generates printable OMR sheets. The agent (Claude) builds and
maintains the whole project. Read this file first, then the docs it points to.

## Source of truth
**`docs/FEATURES.md` is the product spec, written by the user.** It defines what gets built and
in which version. If any other doc or the current code disagrees with it, FEATURES.md wins. Record
the conflict in `docs/PROGRESS.md` → "Conflicts", and don't resolve it without the user.

## Working rules (from the user)
- **Do only what the user asks.** No extra features, refactors, fixes or "while I'm here" changes.
  If something else looks worth doing, mention it and wait for approval.
- **Build only what is in `docs/FEATURES.md`** (spec principle 4: "Nothing is built that is not
  listed in this file").
- The product must look **classy, made for teachers, and never like AI slop**. `docs/UI_GUIDE.md`
  (v2 "Ink & Paper") is binding for every UI change.
- Fully on-device and offline: no server, no upload, no account, no runtime downloads.

## Start-of-session checklist
1. Read `docs/FEATURES.md`, then `docs/PROGRESS.md`: what is done, partial, missing, and the open
   decisions.
2. Skim `docs/DECISIONS.md` before changing anything architectural.
3. Work only on what the user asks for in the session.
4. Before ending a session: update `docs/PROGRESS.md` (statuses, session log line) and record any
   new architectural choice in `docs/DECISIONS.md`.

## Docs map
| File | Purpose |
|---|---|
| `docs/FEATURES.md` | **Product spec and release plan (V1/V2/V3). Source of truth.** |
| `docs/PROGRESS.md` | Status of every spec feature against the code, plus conflicts, open decisions and the session log. |
| `docs/ROADMAP.md` | Version 1 / 2 / 3 plan, mirroring FEATURES.md §5. |
| `docs/DESIGN.md` | Architecture, module boundaries, data model, OMR pipeline. |
| `docs/SHEET_SPEC.md` | Exact printed-sheet geometry. Changing it breaks old printed sheets. |
| `docs/UI_GUIDE.md` | Visual identity (Ink & Paper), anti-slop rules, screens, tone. Binding. |
| `docs/DECISIONS.md` | Architecture decision records (ADR log). |
| `docs/TESTING.md` | Test strategy, how to run tests, accuracy targets. |
| `docs/SETUP.md` | Toolchain, emulators, build/run commands on this machine. |

## Environment (this machine)
- Flutter SDK: `C:\src\flutter` (stable 3.50.2, Dart 3.14.2). On user PATH; in a fresh shell
  you may need `$env:Path += ';C:\src\flutter\bin'`.
- Android SDK: `%LOCALAPPDATA%\Android\Sdk`. JDK 17 (Temurin) via `JAVA_HOME`.
- `sdkmanager.bat` splits arguments on `;` — install packages with `--package_file=<file>`.
- Windows Developer Mode must be ON for plugin builds (symlinks).
- Emulators: `OMR_API24_Min` (Android 7.0) and `OMR_API36_Dev` (Android 16, daily dev).
  The spec's minimum is Android 8.0 (API 26). There is no API 26 emulator yet (see PROGRESS → Conflicts).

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
- Android min SDK: the spec says API 26; the code is currently pinned to `minSdk = 24` in
  `android/app/build.gradle.kts`. Don't change it until the user decides (PROGRESS → Conflicts).
- Material 3 widgets, styled per `docs/UI_GUIDE.md` (Ink & Paper tokens, Source Serif 4 +
  IBM Plex Sans bundled as assets). Light + dark. No hard-coded colours outside `lib/ui/theme/`.
- Every engine change needs a synthetic-sheet test (see `docs/TESTING.md`).
- Commit only when the user asks; branch off `main` first.
