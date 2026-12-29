# FINORA — Learn. Practice. Grow.

One Flutter app integrating the original FINORA Quiz project, the original FinLearn reels handoff, and the third Paper Trading module. AI question generation remains out of scope.

## Run in VS Code (Windows)

1. Extract the ZIP and open the **FINORA** folder (the folder containing pubspec.yaml).
2. Make sure Flutter is on PATH; the original project requires Dart ^3.13.7, so use the Flutter version you used for the quiz project (or another compatible release).
3. Open **Terminal → New Terminal** and run:

```powershell
flutter doctor
flutter pub get
flutter run -d chrome
```

Use **Continue in demo mode**. Enter your name; email is optional. The demo is a single device-local profile, not real authentication. No password is stored. In Chrome, use the same local origin/port as your previous session to retain web SharedPreferences. If desired, specify `--web-port=8080` consistently for future sessions.

For Android, enable USB debugging/connect an Android device or launch an emulator, then run:

```powershell
flutter devices
flutter run -d <device-id>
```

Replace the device placeholder with the actual ID. Do not run the Windows native desktop target for the video feed. On iOS, use a Mac with Xcode and CocoaPods. Chrome may require a tap to start audio/video due to browser autoplay rules.

## Optional Firebase sign-in and profile

The demo needs no setup. The configured path uses Firebase email/password auth and Firestore for name/email. Learning progress remains local. No cloud progress or live leaderboard is implemented.

1. In your team's Firebase project, register the app for the target platform (Web for Chrome; Android using the existing package ID `com.example.flutter_application_1`; iOS using the existing Runner bundle ID). Use the platform's own client app configuration.
2. Enable Email/Password in Authentication and enable Firestore. Ensure the Chrome test hostname (e.g. localhost) is an authorized domain if needed.
3. Use secure Firestore rules for per-user profiles. Review the supplied `firestore.rules` before deploying it; do not replace rules for an existing team database without checking them.
4. Copy `firebase-config.example.json` to `firebase-config.json`, populate the client API key, app ID, messaging sender ID, project ID and (for web) auth domain. These are normal Firebase client configuration values, not admin or service-account credentials. Never put backend secrets into Flutter.
5. Run the matching platform:

```powershell
flutter pub get
flutter run -d chrome --dart-define-from-file=firebase-config.json
```

For Android or iOS use your platform-specific config values and device ID. Firebase initialization uses explicit options (no config was supplied), so the true login/registration/reset flow is shown only when the required config values are provided. If cloud profile save fails, the profile screen offers retry. If setting up a native target requires its additional configuration, follow the FlutterFire console setup for that platform.

## Progress and preservation

- Original quiz preference names and question rotations remain unchanged in local demo mode. Original application/package ID is preserved, so the installed app can keep progress when updated in place under the same signature. A fresh installation or a different browser origin cannot automatically access prior device data.
- Real Firebase users use UID-prefixed versions of the existing progress keys; legacy demo data is not automatically transferred into a real account or copied to other users. No cloud sync yet.
- Each of the six categories still has the original 15 questions (90 total), 5 per attempt, original XP rules and 100-XP category milestones. The common profile also displays an overall level, derived from total XP at 100 XP per level.
- All nine original handoff MP4s and lessons.json are byte-for-byte unchanged. Reels use existing seven-lesson and two-lesson groups and the original end-of-group quizzes. Watching videos does not award additional XP.
- The dashboard and profile use a lightweight read adapter over existing progress.
- The existing custom-painted NORA kitten and category animals are reused; no external mascot asset was fabricated.
- The leaderboard is explicitly demo/sample data. Weekly/monthly tabs retain the original illustrative ranking logic.
- A single local demo profile exists per device; changing its displayed name is not a separate account.

## Files created/modified

- `lib/main.dart`: single MaterialApp and boot/session gate.
- `lib/quiz/quiz_module.dart`: existing quiz source moved intact in structure; removed standalone entry/application, adjusted route refresh, awaited quiz reward persistence, prevented repeat completion, and added persistent badge history using a new additive preference key.
- `lib/core/progress_preferences.dart`: scoped preferences adapter.
- `lib/core/auth_service.dart`: optional Firebase login/register/reset/profile plus demo session.
- `lib/core/progress_service.dart`: read-only dashboard progress and last feature.
- `lib/screens/welcome.dart`, `auth_screen.dart`, `home_shell.dart`: onboarding, auth, dashboard, navigation, profile.
- `lib/video_lessons/`: original reels feature; feed back navigation and video lifecycle fixes, scoped progress storage.
- `assets/video_lessons/`: original manifest and original nine videos unchanged.
- `pubspec.yaml`: added video + optional Firebase packages and asset registrations.
- `android/app/build.gradle.kts`, Android manifest, iOS project deployment target, iOS display name, web metadata: platform setup and FINORA branding.
- `firebase-config.example.json`, `firestore.rules`, `test/`, README and .gitignore: configuration, setup and tests.

## Tests / verification

**Executed here:** archive and manifest integrity checks; all nine manifest file paths exist and their bytes match the provided handoff exactly; manifest bytes unchanged; verified six categories and 90 original question entries; one root pubspec and one app entry point; checked source imports and YAML structure.

**Not executed here:** Flutter CLI is unavailable in the build environment, so package resolution, analyzer, Dart widget/unit tests, Chrome playback, and Android/iOS build/runtime have NOT been verified. The existing integrated app ZIP was used as the baseline and the stock feature was added from the supplied paper-trading ZIP. No remote repository changes have been made.

After extracting, run:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Manual checklist: Skip/finish onboarding, enter demo, open all three features from Home and bottom navigation, watch a video to completion and return, confirm video count; swipe to another video and verify pause; complete a 5-question quiz and check XP/streak/category progress, return to the learning path and dashboard; open leaderboard/profile, restart the app, verify saved progress. Repeat on Android. Test real Firebase login/register/logout/password reset and separate-account progress only after configuration.

## Paper Trading addition

The Paper Trading screen is a third feature, available from the **Stock Market Simulator** dashboard card (Start Trading) and the **Stocks** bottom navigation tab. The home screen has matching Learn, Practice, and Simulate cards. It does not replace the existing onboarding, authentication, quiz or video-learning flows.

### Current implementation

- ₹10,00,000 virtual starting balance, stored separately for each signed-in UID (or the local demo profile).
- Curated illustrative Indian stock universe with deterministic, seeded simulated quote changes.
- Market search, buy/sell orders, 0.1% simulated transaction charge, cash/holdings validation, average buy price, holdings gains/losses before fees, and total portfolio P&L net of fees.
- Adjustable 1x–120x simulation clock, pause/resume, local persistence, reset confirmation and recent order history. Simulated price updates occur on crossed minute boundaries on weekdays; long reopen-time catch-up replays up to 1,440 simulated minutes. The quote stays fixed while an order dialog is open.
- Uses the existing Flutter + SharedPreferences stack and does not add packages.

### Important architecture boundary

The supplied project is a **Flutter application**; this integration does not introduce a separate website or backend. Its existing authentication is Firebase email/password when configured, plus a device-local demo mode; its current Firestore usage only saves basic user profiles. To preserve the existing project, this implementation follows its Flutter architecture and stores paper-trading state in user-scoped SharedPreferences.

Consequently, this is a local-device paper-trading prototype, **not yet** a production/server-authoritative implementation. It does not provide cross-device portfolio sync, shared multi-user market state, a backend simulation worker, exchange holiday calendars, limit orders, verified company financial statements, full OHLCV history, or server-enforced security. Prices and financial data are illustrative; they are not live NSE data and must not be treated as investment information. For production, move the quote engine and trade execution to trusted backend services and persist user accounts, orders and snapshots in Firestore with server-side validation/transactions .

### Run and check

From the `FINORA` folder:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

### Three-feature integration notes

- Revised only the common dashboard/navigation, last-feature preference reader, and supplied paper-trading module. Quiz code, video lessons, original assets, Firebase/demo flow, package ID and dependency declarations are unchanged.
- No new dependencies. Stock state uses the existing `finora_paper_v1_<user key>` preference, separate from quiz and reel keys; Reset Account resets only this stock simulator.
- Added Dart tests for buy/sell and fees, invalid orders, persistence, user isolation, minute-boundary quote updates, pause/reset, and the stock tab. These are included for your local Flutter SDK; Flutter is not installed in this workspace so the new tests and runtime build have not been executed here.
- For the existing working installation, stop Flutter, back up your old source folder, and extract this new project. Keep the same web origin/port or same mobile application ID to retain stored learning progress. Avoid clearing app/browser data. Run `flutter pub get` and `flutter run -d chrome`. If your previous Chrome app used a fixed port, use that same port.
