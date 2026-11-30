# Pilgrim's Path

A free Bible game for Android (Play Store) and the web (Firebase Hosting).

- **Daily Verse**: one verse puzzle a day, the same for everyone. Players get streaks, share their result as emoji (like the daily word-puzzle trend) and appear on a daily leaderboard.
- **The Journey**: 8 chapters, Genesis → Revelation, 32 levels across three mini-games:
  - **Scroll Restore**: tap the torn verse fragments back into order.
  - **Who Am I?**: guess the Bible character from as few clues as possible.
  - **Timeline**: drag events into chronological order.

All Scripture is **King James Version (public domain)**.

## Architecture: no backend, no cost

| Piece | How |
|---|---|
| App | Flutter (Dart), one codebase for Android, web and later iOS |
| Content | JSON in `assets/content/`, bundled in the app (works offline, 0 Firestore reads) |
| Daily puzzle | Generated on the device from the date (`lib/logic/daily_puzzle.dart`), so no server or Cloud Function is needed |
| Progress | Stored on the device (`shared_preferences`), backed up to Firestore when online |
| Auth | Firebase anonymous sign-in |
| Leaderboard | Firestore `daily/{date}/scores/{uid}`, validated by `firestore.rules` |
| Web + privacy policy | Firebase Hosting (`build/web`, `web/privacy.html`) |

It runs on the free **Spark plan**. Spark has no billing account, so you can never be charged. If a daily quota runs out, the leaderboard pauses until the next day and the game keeps working.
Do **not** add Cloud Functions or Cloud Storage: both need the paid Blaze plan.

If Firebase is not configured, the app still runs fully offline (the leaderboard shows "needs internet").

```
lib/
  main.dart                 app start; cloud starts in the background
  config.dart               app name, hosting URL
  data/content.dart         content models + loader
  data/progress.dart        stars, streaks, daily results (local + cloud merge)
  logic/daily_puzzle.dart   deterministic daily puzzle + scoring/share text
  logic/verse_tokens.dart   tokenizing, fragments, shuffles, stars
  services/cloud_service.dart  Firebase auth / Firestore (best effort)
  ui/                       screens and games
assets/content/             verses, events, characters, journey (levels)
firestore.rules             the "backend": security + validation
```

## Develop

Flutter is installed at `D:\tools\flutter`. Add `D:\tools\flutter\bin` to your PATH, then:

```powershell
flutter pub get
flutter test
flutter run -d chrome
```

### Building on this PC

Windows **Smart App Control** blocks Flutter's native tools (`impellerc.exe`, `gen_snapshot.exe`). That breaks `flutter test`, `flutter build web` and `flutter build apk` on this PC. `flutter analyze` still works. Your options:

- **Cloud build (free):** push the repo to GitHub. `.github/workflows/android.yml` runs the tests and builds the APK and AAB.
- **Turn off Smart App Control** (Windows Security → App & browser control → Smart App Control → Off). Everything then builds locally. On Windows 11 it **cannot be turned back on** without resetting Windows; Microsoft Defender antivirus stays on either way.

`android/gradle.properties` sets `kotlin.incremental=false`. This works around a Kotlin cache bug that occurs when the project (D:) and the pub cache (C:) are on different drives.

## One-time Firebase setup (free)

1. Create a project in the Firebase console (Spark plan). Do not enable Google Analytics if you want zero extra setup.
2. **Authentication → Sign-in method → Anonymous → Enable.**
3. **Firestore Database → Create database** (production mode, pick a region close to your players).
4. Connect the app (this overwrites the placeholder `lib/firebase_options.dart`):
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<your-project-id> --platforms=android,web
   ```
5. Set the hosting URL in `lib/config.dart` (`AppConfig.appUrl`) and your contact email in `web/privacy.html` (replace `CONTACT_EMAIL`).
6. Deploy the rules and the web version:
   ```powershell
   firebase use <your-project-id>
   flutter build web --release
   firebase deploy --only firestore:rules,hosting
   ```

## Publishing to Google Play

1. Play Console developer account: **$25 one-time**.
2. **Upload key (done):** `C:\Users\HP\pilgrims-upload.jks`, alias `upload`, owner `CN=Eden Studios`.
   SHA-256: `0D:90:0D:E5:F1:D1:8A:F4:A3:68:8D:81:99:C6:10:3D:A6:24:4A:6D:07:CE:B8:F9:3E:76:3A:EF:A6:54:04:E9`.
   Keep a backup of the `.jks` file and its password somewhere safe.
3. **CI signing (done):** GitHub secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD` and `KEY_ALIAS` are set, so every Actions build is signed with this key. For a local build instead, create a git-ignored `android/key.properties` with `storePassword`, `keyPassword`, `keyAlias=upload` and `storeFile`.
4. Bundle to upload: `app-release.aab` from the latest green Actions run (Artifacts → `pilgrims-path-android`).
5. In Play Console: privacy policy URL = `https://<project>.web.app/privacy.html`, complete Data Safety (collects: app activity and user IDs, not shared, not used for ads), content rating (IARC), target audience **13+**.
6. **New personal accounts must run a closed test with at least 12 testers for 14 days** before production.

Package name: `com.pilgrimspath.app` (in `android/app/build.gradle.kts`). It cannot change after the first upload.

## Adding content

- Verses → `assets/content/verses.json` (public-domain text only: KJV, WEB, BSB).
- Characters (exactly 4 clues, vague → obvious) → `characters.json`.
- Events → `events.json`; timeline levels list event ids **in correct order** in `journey.json`.
- New levels/chapters → `journey.json`.
- Run `flutter test`: it checks every id exists, every day of the year makes a playable puzzle, and verses don't repeat before the pool is used up.

Note: adding or removing verses reshuffles future daily puzzles. Ship content changes together with an app update.

## Yearly maintenance (about 1 hour)

Google Play requires a recent `targetSdk` every year, or the app is hidden from new users. Once a year:

```powershell
flutter upgrade
flutter pub upgrade
flutter test
flutter build appbundle --release
```

Bump `version:` in `pubspec.yaml` (e.g. `1.0.1+2`) and upload.

## Store artwork

Ready to upload, in `store/`:
- `icon-512.png`: Play Store app icon
- `feature-graphic-1024x500.png`: feature graphic
- `screenshots/01_home.png` … `06_timeline.png`: 1080×1920 phone screenshots with captions

To regenerate them:
1. Icon and feature graphic: `python design/make_art.py`, then `dart run flutter_launcher_icons` for the in-app icons.
2. Screenshots need a web build in `build/web`, e.g. the `pilgrims-path-web` artifact from GitHub Actions:
   ```powershell
   node --experimental-websocket design/screenshots.mjs design/shots.json
   python design/frame_shots.py
   ```
   `design/shots.json` fakes the date (5 Feb 2026 = Proverbs 3:5-6) and seeds sample progress. Firebase calls are blocked, so nothing reaches the live database. `dart run design/daily_lookup.dart` lists which verse appears on which date.

## Still to do before launch

- Optional: Firebase App Check (Play Integrity) to harden the leaderboard; Google sign-in so progress survives reinstalls; more verses (the daily pool repeats after 52 days).
