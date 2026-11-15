import '../models/resource.dart';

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