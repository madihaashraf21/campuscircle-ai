# CampusCircle AI

A Flutter mobile app that helps university students study and get guidance from seniors in one place: mentorship, study resources, and Gemini-powered summaries and quizzes.
CS-281 Mobile Computing semester project, Air University Multan Campus.


## Tech Stack
Flutter, Dart, Firebase Authentication, Cloud Firestore, SQLite, Gemini API

## Getting Started

**Requirements:** Flutter SDK, Git, VS Code (with the Flutter and Dart extensions).

1. Clone the repository:
   ```
   git clone https://github.com/<your-username>/campuscircle-ai.git
   cd campuscircle-ai
   ```
2. Create your own branch (team members only):
   ```
   git checkout -b feature/<your-module>
   ```
3. Install packages:
   ```
   flutter pub get
   ```
4. Add your keys: copy `env.example.json` to `env.json` and fill in your Gemini API key.
5. Run the app:
   ```
   flutter run --dart-define-from-file=env.json
   ```

## Working Rules
- No direct pushes to `main`; use your own branch and open a Pull Request.
- Work only inside your own module.
- Never commit API keys.
