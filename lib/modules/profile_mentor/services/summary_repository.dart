import '../../../core/database/app_database.dart';
import 'gemini_service.dart';

class SavedSummary {
  final int id;
  final String title;
  final String summary;
  final List<String> keyPoints;
  final DateTime createdAt;

  const SavedSummary({
    required this.id,
    required this.title,
    required this.summary,
    required this.keyPoints,
    required this.createdAt,
  });
}

class SummaryRepository {
  Future<void> save({
    required String title,
    required SummaryResult result,
  }) async {
    final db = await AppDatabase.instance.database;
    await db.insert('summaries', {
      'title': title,
      'summary': result.summary,
      'key_points': result.keyPoints.join('\n'),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<SavedSummary>> getAll() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query('summaries', orderBy: 'id DESC');
    return rows.map((r) {
      final points = (r['key_points'] as String)
          .split('\n')
          .where((e) => e.trim().isNotEmpty)
          .toList();
      return SavedSummary(
        id: r['id'] as int,
        title: r['title'] as String,
        summary: r['summary'] as String,
        keyPoints: points,
        createdAt: DateTime.tryParse(r['created_at'] as String) ??
            DateTime.now(),
      );
    }).toList();
  }

  // Kitni rows delete hui wo return karta hai (1 = deleted, 0 = nahi mili)
  Future<int> delete(int id) async {
    final db = await AppDatabase.instance.database;
    return db.delete('summaries', where: 'id = ?', whereArgs: [id]);
  }
}