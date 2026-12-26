<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/banner-dark.png">
  <img alt="OMRCheck. Mark answer sheets with the phone in your pocket." src="docs/images/banner-light.png" width="100%">
</picture>

<br><br>

<a href="https://github.com/mazidzomader/OMRCheck/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/mazidzomader/OMRCheck?style=flat-square&label=release&color=1F2A44"></a>
<a href="https://github.com/mazidzomader/OMRCheck/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/mazidzomader/OMRCheck/total?style=flat-square&label=downloads&color=1F2A44"></a>
<a href="#download"><img alt="Android 8.0 and up" src="https://img.shields.io/badge/Android-8.0%2B-2E6B3F?style=flat-square&logo=android&logoColor=white"></a>
<a href="#build-it-yourself"><img alt="Built with Flutter" src="https://img.shields.io/badge/Flutter-3.50-1F2A44?style=flat-square&logo=flutter&logoColor=white"></a>
<a href="#private-by-design"><img alt="Works offline" src="https://img.shields.io/badge/works-offline-2E6B3F?style=flat-square"></a>
<a href="#screens"><img alt="English and Bangla" src="https://img.shields.io/badge/language-English%20%7C%20%E0%A6%AC%E0%A6%BE%E0%A6%82%E0%A6%B2%E0%A6%BE-946000?style=flat-square"></a>

**An on-device app for teachers.** Print your own answer sheets, photograph the filled ones,<br>
and get every student's marks. No OMR machine, no hand checking, no internet.

[**Download the APK**](https://github.com/mazidzomader/OMRCheck/releases/latest) &nbsp;·&nbsp; [Screens](#screens) &nbsp;·&nbsp; [What it does](#what-it-does) &nbsp;·&nbsp; [How it reads a sheet](#how-it-reads-a-sheet) &nbsp;·&nbsp; [Build it yourself](#build-it-yourself)

<br>

<img alt="Demo: the app marks a sample sheet at 25 out of 30 and flags a double mark. One tap corrects it to 26. Then the class results, question analysis and written summary." src="docs/images/demo.gif" width="820">

</div>

## Why

In many schools, OMR sheets are still checked by an expensive dedicated machine or, more often, by
hand. Both are slow and both make mistakes. Almost every teacher already carries an Android phone.
OMRCheck turns that phone into a careful, consistent marker that works anywhere, even in a
classroom with no signal.

## Screens

<table>
<tr>
<td align="center" width="25%"><img alt="Set up the sheet" src="docs/images/new-exam.png"><br><sub><b>Set up the sheet</b></sub></td>
<td align="center" width="25%"><img alt="Print it on one A4 page" src="docs/images/answer-sheet.png"><br><sub><b>Print it on one A4 page</b></sub></td>
<td align="center" width="25%"><img alt="Check each reading" src="docs/images/check-and-save.png"><br><sub><b>Check each reading</b></sub></td>
<td align="center" width="25%"><img alt="See the whole class" src="docs/images/exam.png"><br><sub><b>See the whole class</b></sub></td>
</tr>
<tr>
<td align="center" width="25%"><img alt="Find the hard questions" src="docs/images/question-analysis.png"><br><sub><b>Find the hard questions</b></sub></td>
<td align="center" width="25%"><img alt="Read a plain summary" src="docs/images/class-summary.png"><br><sub><b>Read a plain summary</b></sub></td>
<td align="center" width="25%"><img alt="Dark theme" src="docs/images/exam-dark.png"><br><sub><b>Dark theme</b></sub></td>
<td align="center" width="25%"><img alt="Bangla interface" src="docs/images/exam-bangla.png"><br><sub><b>Bangla interface</b></sub></td>
</tr>
</table>

<sub>Names and marks in these pictures are made up.</sub>

## What it does

| | |
|---|---|
| **Make the sheet** | Choose the number of questions, options (A–B up to A–E), roll digits, an optional set code (A–D), and optional title, name and date fields. A live preview shows the exact A4 page before you print. Every sheet fits on one page. |
| **Or use your own** | Set up a board or school sheet once from a photo of a blank one, and any exam can use it. |
| **Mark the sheets** | Take a photo, choose one from the gallery, or import a PDF with one student per page. Tilt, rotation and uneven light are corrected automatically. Blurred, glare-washed or cut-off photos are caught and you're asked to retake them. |
| **Read every mark** | Filled, empty, lightly marked and erased bubbles; double marks and blanks; the roll number; and the set code, so each student is marked against the right key. |
| **Mark it your way** | Marks per question, negative marking, sections worth different marks, more than one accepted answer, and cancelled questions that give everyone the marks. Score, percentage, grade and pass/fail appear instantly. |
| **Check before saving** | The sheet appears with each answer marked right or wrong and the correct answer shown. Anything unclear is highlighted. Tap a bubble to correct it, and the score updates on the spot. |
| **Keep the results** | Results stay on the phone. Fix the answer key later and every saved sheet is re-marked without rescanning. You're warned about duplicate roll numbers. Export to Excel, CSV or a printable PDF. |
| **Know the class** | Import a class list and see who has no sheet. Average, pass rate, score distribution, most-missed questions, a summary in plain words, and a report card for each student. |

## Private by design

- **Fully on-device.** Photos and PDFs are processed on the phone. Nothing is uploaded.
- **Offline first.** Every feature works without internet.
- **No account.** Open the app and start marking.

## Download

Get the APK from the [latest release](https://github.com/mazidzomader/OMRCheck/releases/latest) and open it on the phone. Android will ask you
to allow installs from your browser or file manager the first time.

| File | For |
|---|---|
| `OMRCheck-…-arm64-v8a.apk` | Almost every phone from the last several years. **Start with this one.** |
| `OMRCheck-…-armeabi-v7a.apk` | Older 32-bit phones |
| `OMRCheck-…-x86_64.apk` | Emulators and Chromebooks |

> [!NOTE]
> So far the app has been tested with simulated photos and on emulators, not with real printed sheets and a
> real phone camera. Compare the marks with the paper sheets before you rely on them.

**Printing tip:** print sheets at 100% ("actual size") on plain white A4. Students should fill
bubbles completely with a black or blue pen or a dark pencil.

## How it reads a sheet

```mermaid
flowchart LR
  A[Photo or<br>PDF page] --> B[Find the four<br>corner squares]
  B --> C[Flatten<br>the page]
  C --> D{Sharp, whole,<br>no glare?}
  D -- No --> E[Ask for<br>a retake]
  D -- Yes --> F[Measure every<br>bubble]
  F --> G{Clear?}
  G -- Yes --> H[Mark it]
  G -- No --> I[Show it to<br>the teacher]
  H ~~~ S[&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;]
  classDef default fill:#1F2A44,stroke:#A9B8DA,color:#FFFFFF
  classDef spacer fill:none,stroke:none,color:transparent
  class S spacer
```

Each bubble is compared with the paper around it, so shadows don't count as marks. A small on-device model
gives a second opinion, and any disagreement is flagged.

The printable sheet and the scanner share one layout definition, so a sheet printed by the app is
always readable by the app. Unclear marks are never guessed silently; they are shown to the
teacher.

## Status

Versions 1 and 2 are built. The status of every feature is tracked in
[`docs/PROGRESS.md`](docs/PROGRESS.md).

| Version | Focus |
|---|---|
| **1 — MVP** | Sheet generator, camera / gallery / PDF scan, roll and set-code reading, marking scheme, review and correction, CSV and PDF export. Built; still to be tested with real printed sheets. |
| **2** | Batch mode, item analysis, backup and restore, an on-device mark classifier, Bangla interface, support for existing board sheets. Built. |
| **3** | Handwriting reading, desktop polish, plain-language class summaries — all on-device. Only the class summaries are built. |

The full product spec is [`docs/FEATURES.md`](docs/FEATURES.md).

## Build it yourself

You need Flutter (stable), the Android SDK and JDK 17.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Build release APKs:

```powershell
flutter build apk --release --split-per-abi
```

If that stops in Android lint, [`docs/SETUP.md`](docs/SETUP.md#builds) has the workaround.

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
