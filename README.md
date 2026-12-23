# CampusCircle AI

A Flutter mobile app that helps university students study and get guidance from seniors in one place: AI quizzes and summaries, a shared study resource library, and peer mentorship.

Mobile Computing Lab semester project, Air University.

## Team

| Member | Roll No. | Module |
|---|---|---|
| Madiha Ashraf | 243744 | Authentication, AI Quiz, Firebase and SQLite setup (team lead) |
| Ammara Abid | 243756 | Study Resources (Campus Library, Drive links, offline bookmarks) |
| Bakhtawar Mukhtiar | 243730 | AI Notes Summary, Profiles and Mentorship |

## Features

- **Account:** register with a university email (.edu.pk), email verification, login, forgot password, logout, delete account
- **AI Quiz:** a quiz from your notes (Gemini), result with review, quiz history (swipe to delete), weak topic practice
- **AI Notes Summary:** summary and key points from your notes, saved for offline reading, quiz from the same notes
- **Study Resources:** share notes and past papers with your university, Drive links, search and filters, offline bookmarks
- **Mentorship:** profiles, senior list with match score, requests (send, cancel, accept, reject), block, report and unblock

## Tech Stack

Flutter 3.47 (Dart 3.13), Firebase Authentication, Cloud Firestore, SQLite (`sqflite`), Google Gemini API

## How to Run

**You need:** Flutter SDK 3.47 or newer, an Android phone or emulator, and VS Code or Android Studio.

1. Open the project folder in a terminal.
2. Install packages:
   ```
   flutter pub get
   ```
3. Check that these files are in place (they come with the submitted ZIP and are not on GitHub):
   - `android/app/google-services.json` (Firebase for Android)
   - `lib/firebase_options.dart` (Firebase settings)
   - `env.json` (Gemini key). If it is missing, copy `env.example.json` to `env.json` and put a Gemini API key in it.
4. Connect the phone with USB debugging on, then run:
   ```
   flutter devices
   flutter run -d <device-id> --dart-define-from-file=env.json
   ```
   Without `--dart-define-from-file=env.json` the app opens, but quizzes and summaries show "API key is missing".
5. Optional, in Chrome: `flutter run -d chrome --dart-define-from-file=env.json`

**Check the code and run the tests:**
```
flutter analyze
flutter test
```

**Note:** SQLite does not run in a web browser. On Chrome, quiz history, saved summaries and saved resources are not stored. Test them on the phone.

## Project Structure

```
lib/
  main.dart                  app start, theme, routes
  core/                      shared: Home, theme, database, auth guard
  modules/auth_quiz/         Madiha: login, register, AI quiz, history
  modules/profile_mentor/    Bakhtawar: summary, profile, mentorship
  modules/resources/         Ammara: study resources
firestore.rules              database security rules
docs/CONTRACT.md             shared rules between the three modules
```

## Tools, Templates and AI Help Used

- **Packages:** firebase_core, firebase_auth, cloud_firestore, sqflite, path, http, url_launcher, cupertino_icons; flutter_launcher_icons, flutter_lints and flutter_test for development only
- **Services:** Firebase (Authentication, Cloud Firestore) and the Google Gemini API, which the app uses to make quizzes and summaries
- **Template:** none. The project started from the default `flutter create` app.
- **References:** official Flutter, Dart, Firebase (FlutterFire) and Gemini API documentation
- **AI help during development:** Claude (Claude Code) and ChatGPT, for code review, debugging, interface improvements, Git help and testing steps. The team reviewed, tested and is responsible for all submitted code.

## Working Rules

- No direct pushes to `main`; use your own branch and open a Pull Request.
- Work only inside your own module.
- Never commit API keys.
