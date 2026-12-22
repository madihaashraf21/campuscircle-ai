# CampusCircle AI - Shared Contract

All three modules follow this file. If something here needs to change, tell Madiha first and update this file in the same Pull Request.

## 1. Ownership

| Module | Owner | Folder |
|---|---|---|
| Auth, AI Quiz, SQLite (quiz history + resources database) | Madiha | `lib/modules/auth_quiz/` |
| AI Summary, Profiles, Mentorship (Firestore) | Bakhtawar | `lib/modules/profile_mentor/` |
| Study Resources screens | Ammara | `lib/modules/resources/` |

Shared files (`lib/main.dart`, `lib/core/`) are edited by Madiha only.

## 2. Packages

Add these in `pubspec.yaml` (Madiha adds them once, in `main`):
`firebase_core`, `firebase_auth`, `cloud_firestore`, `sqflite`, `path`, `http`, `url_launcher` (opens resource links)

Note: `sqflite` does not run on Chrome. Test SQLite features on the Android phone or emulator.

## 3. Named routes

Already defined in each module's `*_routes.dart` file. Do not rename them.

| Route | Module |
|---|---|
| `/login`, `/register`, `/quiz-input`, `/quiz`, `/quiz-result`, `/quiz-history` | Madiha |
| `/summary-input`, `/summary`, `/saved-summaries`, `/profile`, `/mentors`, `/mentor-details`, `/requests`, `/blocked-users` | Bakhtawar |
| `/resources`, `/add-resource`, `/resource-details`, `/saved-resources` | Ammara |

Need a new route? Ask Madiha, or add it only inside your own `*_routes.dart` file.

## 3b. Signed-in user

Every module gets the current user from Firebase Authentication:

```dart
final user = FirebaseAuth.instance.currentUser; // user?.uid is the user ID
```

Do not build your own login. Madiha's module handles it.

## 4. SQLite tables (one database file: `campuscircle.db`)

Madiha creates and opens the database in `lib/core/database/app_database.dart`. Database version is **2**. Table names are fixed:

```sql
CREATE TABLE quiz_attempts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  total_questions INTEGER NOT NULL,
  correct_answers INTEGER NOT NULL,
  percentage REAL NOT NULL,
  created_at TEXT NOT NULL,
  details TEXT                -- added in version 2: questions and answers as JSON, used to review past attempts
);

CREATE TABLE summaries (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  summary TEXT NOT NULL,
  key_points TEXT NOT NULL,   -- key points joined with a newline
  created_at TEXT NOT NULL
);

CREATE TABLE resources (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  subject TEXT NOT NULL,
  semester INTEGER NOT NULL,
  category TEXT NOT NULL,     -- 'Notes' or 'Past Paper'
  description TEXT,
  is_bookmarked INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
);
```

(Bookmarks are the `is_bookmarked` column on `resources`, so there is no separate bookmarks table.)

Table owners: Madiha owns `quiz_attempts` and the database setup, Bakhtawar owns `summaries`, Madiha writes the `resources` database code and Ammara uses it through the interface below.

## 5. Resource model and repository interface

This SQLite table holds only the resources a student saves on their phone. The shared campus library is in Firestore (see section 6) and uses `lib/core/repositories/firestore_resource_repository.dart`.

```dart
// lib/core/models/resource.dart
class Resource {
  final int? id;
  final String title;
  final String subject;
  final int semester;
  final String category;      // 'Notes' or 'Past Paper'
  final String description;
  final bool isBookmarked;
  final DateTime createdAt;

  const Resource({
    this.id,
    required this.title,
    required this.subject,
    required this.semester,
    required this.category,
    this.description = '',
    this.isBookmarked = false,
    required this.createdAt,
  });
}
```

```dart
// lib/core/repositories/resource_repository.dart
abstract class ResourceRepository {
  Future<List<Resource>> getAll();
  Future<int> insert(Resource resource);
  Future<void> update(Resource resource);
  Future<void> delete(int id);
  Future<List<Resource>> search({
    String? query,
    String? subject,
    int? semester,
    String? category,
  });
  Future<void> setBookmark(int id, bool value);
  Future<List<Resource>> getBookmarked();
}
```

## 6. Firestore collections (Bakhtawar, and `resources` by Ammara)

Collection `users` (document ID = Firebase Auth uid):

| Field | Type |
|---|---|
| name | string |
| university | string |
| department | string |
| semester | number |
| subjects | list of strings |
| skills | list of strings |
| isSenior | boolean |

Collection `mentorship_requests` (document ID = auto-generated):

| Field | Type |
|---|---|
| fromUid | string |
| toUid | string |
| fromName | string |
| subject | string |
| message | string |
| status | string: `pending`, `accepted` or `rejected` |
| createdAt | timestamp |

Collection `resources` (document ID = auto-generated):

| Field | Type |
|---|---|
| title | string, 1 to 120 characters |
| subject | string |
| semester | number |
| category | string: `Notes` or `Past Paper` |
| content | string (notes or description) |
| link | string, optional, up to 500 characters |
| authorUid | string |
| authorName | string |
| emailDomain | string (only students of the same university can read it) |
| createdAt | timestamp |

Only the author can edit or delete a resource. Access is controlled in `firestore.rules`, and the library needs the index in `firestore.indexes.json`.

Madiha's registration screen creates the first `users` document (uid, name, university, semester). Bakhtawar's profile screen then edits it.

## 7. Gemini response formats

Both modules call the Gemini REST API using the key from `--dart-define=GEMINI_API_KEY=...`. Never write the key in code. In the prompt, ask Gemini to reply with JSON only, and strip any ```json fences before parsing.

Quiz (Madiha):
```json
{
  "questions": [
    {
      "question": "What is ...?",
      "options": ["A text", "B text", "C text", "D text"],
      "correctIndex": 1
    }
  ]
}
```

Summary (Bakhtawar):
```json
{
  "summary": "Short summary paragraph.",
  "keyPoints": ["Point one", "Point two", "Point three"]
}
```

## 8. Git rules

1. Never push to `main`. Work on your own branch (`feature/auth-quiz`, `feature/profile-mentor`, `feature/resources`).
2. Edit only your own module folder.
3. Pull the latest `main` into your branch before opening a Pull Request.
4. Never commit `env.json` or any API key.
