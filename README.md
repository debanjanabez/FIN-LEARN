# FINORA — Learn. Practice. Grow.

One Flutter app integrating the original FINORA Quiz project and the original FinLearn reels handoff. The stock simulator and AI generation are deliberately out of scope.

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

**Not executed here:** Flutter CLI is unavailable in the build environment, so package resolution, analyzer, Dart widget/unit tests, Chrome playback, and Android/iOS build/runtime have NOT been verified. The GitHub connection did not succeed; the exact supplied quiz ZIP was used instead. No remote repository changes have been made.

After extracting, run:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Manual checklist: Skip/finish onboarding, enter demo, open both features from Home and bottom navigation, watch a video to completion and return, confirm video count; swipe to another video and verify pause; complete a 5-question quiz and check XP/streak/category progress, return to the learning path and dashboard; open leaderboard/profile, restart the app, verify saved progress. Repeat on Android. Test real Firebase login/register/logout/password reset and separate-account progress only after configuration.
