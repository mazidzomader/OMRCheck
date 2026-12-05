# Roadmap

## M0 — Environment ✔ (mostly)
Flutter, Android SDK, emulators (API 24 minimum, API 36 dev), scaffold, docs.

## M1 — OMR engine
Pure-Dart pipeline: marker detection, orientation, perspective warp, adaptive fill
classification, ID decoding, grading. Synthetic-sheet test suite with ≥ 99.5 % bubble
accuracy across rotation/perspective/noise/lighting variations.

## M2 — App MVP
Exams, answer keys, printable sheets, camera scan, review with tap-to-correct, results,
CSV export, scan-key-from-master-sheet.

## M3 — Product polish
- Design refresh to the "Ink & Paper" identity (`docs/UI_GUIDE.md`, ADR-008).
- Live camera viewfinder with real-time corner-marker detection and auto-capture when
  the sheet is steady and fully in frame.
- Batch mode: continuous scanning, duplicate-ID warning.
- Multiple sets (A/B/C/D question sets) with a set-code bubble row.
- Per-question analytics (difficulty, most chosen wrong option), score histogram.
- PDF result report per exam; per-student result slip.
- Bangla UI localisation (bn) + English; Bangla digits option.
- SQLite (drift) storage, backup/restore to file.
- App icon, splash screen, onboarding.

## M4 — AI enhancements
- On-device TFLite bubble classifier as second opinion on low-confidence bubbles,
  trained on crops collected from teacher corrections (opt-in, local only).
- Support for third-party/board OMR layouts via a template editor (define markers and
  bubble grid on a sample photo).
- Handwritten name/roll OCR from the header (ML Kit text recognition on mobile).

## M5 — Release
Play Store listing, signing, crash reporting (opt-in), privacy policy, iOS TestFlight,
web build on static hosting.
