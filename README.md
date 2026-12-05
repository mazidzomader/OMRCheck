# OMRCheck

Grade OMR (bubble) answer sheets with a phone camera — no OMR machine, no hand checking.

1. **Create an exam**: number of questions (up to 100 with a roll block), options A–D or A–E, roll digits, marks and negative marking.
2. **Print** the generated A4 answer sheet.
3. **Set the answer key** by tapping, or by scanning one filled "master" sheet.
4. **Scan** each student's sheet. The app finds the four corner squares, straightens the page (any rotation, tilt, uneven light), reads every bubble and the roll number, and grades it.
5. **Check & save**: unclear marks (light, erased, double) are highlighted; tap a bubble to fix it.
6. **Results**: averages, hardest questions, CSV export for Excel/Sheets.

Works offline on Android 7.0+, iOS, web and desktop. No photos leave the device.

## Development
```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
Docs for contributors (and the AI agent maintaining the project) are in [`CLAUDE.md`](CLAUDE.md) and [`docs/`](docs/):
progress board, design, sheet spec, UI guide, roadmap, decisions, testing and setup.
