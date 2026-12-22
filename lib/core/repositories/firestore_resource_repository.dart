import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef JsonMap = Map<String, dynamic>;

class CampusResource {
  final String id;
  final String title;
  final String subject;
  final int semester;
  final String category; // 'Notes' or 'Past Paper'
  final String content;
  final String? link;
  final String authorUid;
  final String authorName;
  final String emailDomain;
  final DateTime createdAt;
  // True for a few seconds after adding, until Firebase sets the real date
  final bool isPending;

  const CampusResource({
    required this.id,
    required this.title,
    required this.subject,
    required this.semester,
    this.category = 'Notes',
    required this.content,
    this.link,
    required this.authorUid,
    required this.authorName,
    required this.emailDomain,
    required this.createdAt,
    this.isPending = false,
  });

  factory CampusResource.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as JsonMap?) ?? {};
    final ts = data['createdAt'];
    return CampusResource(
      id: doc.id,
      title: (data['title'] ?? '') as String,
      subject: (data['subject'] ?? 'General') as String,
      semester: _readSemester(data['semester']),
      category: (data['category'] ?? 'Notes') as String,
      content: (data['content'] ?? '') as String,
      link: data['link'] as String?,
      authorUid: (data['authorUid'] ?? '') as String,
      authorName: (data['authorName'] ?? 'Student') as String,
      emailDomain: (data['emailDomain'] ?? '') as String,
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      isPending: ts is! Timestamp,
    );
  }

  // Older documents saved the semester as text, e.g. "3"
  static int _readSemester(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  JsonMap toFirestore() {
    return {
      'title': title.trim(),
      'subject': subject.trim(),
      'semester': semester,
      'category': category,
      'content': content.trim(),
      if (link != null && link!.trim().isNotEmpty) 'link': link!.trim(),
      'authorUid': authorUid,
      'authorName': authorName,
      'emailDomain': emailDomain,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class FirestoreResourceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreResourceRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  CollectionReference get _collection => _firestore.collection('resources');

  String _currentDomain() {
    final email = _auth.currentUser?.email?.toLowerCase().trim() ?? '';
    if (!email.contains('@')) {
      throw StateError('Authenticated university email is required.');
    }
    return email.split('@')[1];
  }

  // All resources of my university, newest first.
  // Category and semester filters run on the phone, so only one
  // Firestore index is needed (see firestore.indexes.json).
  Stream<List<CampusResource>> watchCampusResources({
    String? category,
    int? semester,
  }) {
    final domain = _currentDomain();
    final query = _collection
        .where('emailDomain', isEqualTo: domain)
        .orderBy('createdAt', descending: true);

    return query.snapshots().map(
      (snap) => snap.docs
          .map(CampusResource.fromFirestore)
          .where(
            (r) =>
                (category == null || r.category == category) &&
                (semester == null || r.semester == semester),
          )
          .toList(),
    );
  }

  Future<void> addCampusResource({
    required String title,
    required String subject,
    required int semester,
    required String category,
    required String content,
    String? link,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('User must be signed in.');

    final domain = _currentDomain();
    final resource = CampusResource(
      id: '',
      title: title,
      subject: subject,
      semester: semester,
      category: category,
      content: content,
      link: link,
      authorUid: user.uid,
      authorName: user.displayName ?? user.email!.split('@')[0],
      emailDomain: domain,
      createdAt: DateTime.now(),
    );

    await _collection.add(resource.toFirestore());
  }

  // Only the editable fields change. Author and university stay the same.
  Future<void> updateCampusResource({
    required String resourceId,
    required String title,
    required String subject,
    required int semester,
    required String category,
    required String content,
    String? link,
  }) async {
    await _collection.doc(resourceId).update({
      'title': title.trim(),
      'subject': subject.trim(),
      'semester': semester,
      'category': category,
      'content': content.trim(),
      'link': (link == null || link.trim().isEmpty)
          ? FieldValue.delete()
          : link.trim(),
    });
  }

  Future<void> deleteCampusResource(String resourceId) async {
    await _collection.doc(resourceId).delete();
  }
}
