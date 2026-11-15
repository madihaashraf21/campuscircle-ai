import '../database/app_database.dart';
import '../models/resource.dart';
import 'resource_repository.dart';

class SqliteResourceRepository implements ResourceRepository {
  static const _table = 'resources';

  @override
  Future<List<Resource>> getAll() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(_table, orderBy: 'created_at DESC');
    return rows.map(Resource.fromMap).toList();
  }

  @override
  Future<int> insert(Resource resource) async {
    final db = await AppDatabase.instance.database;
    return db.insert(_table, resource.toMap());
  }

  @override
  Future<void> update(Resource resource) async {
    if (resource.id == null) {
      throw ArgumentError('Cannot update a resource without an id');
    }
    final db = await AppDatabase.instance.database;
    await db.update(
      _table,
      resource.toMap(),
      where: 'id = ?',
      whereArgs: [resource.id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<Resource>> search({
    String? query,
    String? subject,
    int? semester,
    String? category,
  }) async {
    final db = await AppDatabase.instance.database;
    final where = <String>[];
    final args = <Object?>[];

    if (query != null && query.trim().isNotEmpty) {
      final q = '%${query.trim()}%';
      where.add('(title LIKE ? OR description LIKE ? OR subject LIKE ?)');
      args.addAll([q, q, q]);
    }
    if (subject != null && subject.isNotEmpty) {
      where.add('subject = ?');
      args.add(subject);
    }
    if (semester != null) {
      where.add('semester = ?');
      args.add(semester);
    }
    if (category != null && category.isNotEmpty) {
      where.add('category = ?');
      args.add(category);
    }

    final rows = await db.query(
      _table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
    );
    return rows.map(Resource.fromMap).toList();
  }

  @override
  Future<void> setBookmark(int id, bool value) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      _table,
      {'is_bookmarked': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<Resource>> getBookmarked() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      _table,
      where: 'is_bookmarked = 1',
      orderBy: 'created_at DESC',
    );
    return rows.map(Resource.fromMap).toList();
  }
}