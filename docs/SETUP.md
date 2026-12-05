# Setup

## Toolchain on the dev machine
| Tool | Location / version |
|---|---|
| Flutter | `C:\src\flutter`, stable 3.50.2 (Dart 3.14.2), on user PATH |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk` (platforms 24, 34–37, build-tools 36/37) |
| JDK | Temurin 17 (`JAVA_HOME`) |
| Emulator | 37.3.x, WHPX hardware acceleration |

### Windows Developer Mode (required once)
Plugin builds need symlinks: Settings → System → For developers → **Developer Mode: On**
(`start ms-settings:developers`).

## Emulators
| AVD | Image | Purpose |
|---|---|---|
| `OMR_API24_Min` | `system-images;android-24;google_apis;x86_64` | Android 7.0. Below the spec minimum |
| `OMR_API36_Dev` | `system-images;android-36;google_apis_playstore;x86_64` | Daily development |

FEATURES.md sets the minimum at **Android 8.0 (API 26)**. No API 26 emulator exists yet; whether
to add one (and raise `minSdk`) is pending the user's decision (PROGRESS C1).

Create (already done by the agent; for reference):
```powershell
$sdk="$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin"
& "$sdk\avdmanager.bat" create avd -n OMR_API36_Dev -k "system-images;android-36;google_apis_playstore;x86_64" -d pixel_7
```
Note: `sdkmanager.bat` / `avdmanager.bat` split arguments on `;` when called from some shells —
use `--package_file=` for sdkmanager if installs report "Package … not found".

Launch & run:
```powershell
flutter emulators --launch OMR_API36_Dev
flutter run
```
The emulator camera can show a virtual scene; for real testing, push a photo of a printed
sheet: `adb push sheet.jpg /sdcard/Pictures/` and pick it from the gallery.

## Builds
```powershell
flutter build apk --release --split-per-abi   # Android
flutter build web
flutter build windows                         # needs Visual Studio "Desktop development with C++"
```
