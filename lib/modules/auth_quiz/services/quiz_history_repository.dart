import '../../../core/database/app_database.dart';
import '../models/quiz_models.dart';

class QuizHistoryRepository {
  static const _table = 'quiz_attempts';

  Future<int> insert(QuizAttempt attempt) async {
    final db = await AppDatabase.instance.database;
    return db.insert(_table, attempt.toMap());
  }

  Future<List<QuizAttempt>> getAll() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(_table, orderBy: 'created_at DESC');
    return rows.map(QuizAttempt.fromMap).toList();
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clear() async {
    final db = await AppDatabase.instance.database;
    await db.delete(_table);
  }
}
