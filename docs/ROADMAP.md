# Roadmap

Mirrors `docs/FEATURES.md` §5 (the source of truth). Status of each item is in `docs/PROGRESS.md`.

## Version 1 (MVP)
- Sheet generator with the one-page limit (title, questions, options 2–5, roll/ID 0–10,
  set code A–D, optional name/date, live preview, capped input with a disabled Generate button)
- Camera, gallery and PDF scan
- Bubble, roll/ID and set code reading
- Answer key and marking scheme
- Annotated result and manual override
- Local storage, CSV and PDF export

## Version 2
- Batch mode, item analysis, backup and restore
- ML mark classifier (small on-device TFLite model)
- Bangla and English localisation
- Support for existing board sheets through a template builder

## Version 3
- Handwriting reading (student name and ID), on-device model
- Desktop polish
- Smart insights (plain-language class performance, on-device)

## Not yet placed in a version
All built (see PROGRESS), but these FEATURES.md §3 items await the user's placement: review queue; classes, student lists,
roster import, missing-student list; pass rate; score distribution chart; Excel export; report
card PDF; onboarding; app lock; low-end device mode; the "Ink & Paper" design refresh.

## Open decisions (FEATURES.md §6)
1. Confirm limits after a print test.
2. V1: own sheets only, or board sheets too?
3. Grading scale and pass mark defaults.
