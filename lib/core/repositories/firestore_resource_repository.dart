import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef JsonMap = Map<String, dynamic>;

class CampusResource {
  final String id;
  final String title;
  final String subject;
  final String semester;
  final String content;
  final String? link;
  final String authorUid;
  final String authorName;
  final String emailDomain;
  final DateTime createdAt;

  const CampusResource({
    required this.id,
    required this.title,
    required this.subject,
    required this.semester,
    required this.content,
    this.link,
    required this.authorUid,
    required this.authorName,
    required this.emailDomain,
    required this.createdAt,
  });

  factory CampusResource.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as JsonMap?) ?? {};
    final ts = data['createdAt'];
    return CampusResource(
      id: doc.id,
      title: (data['title'] ?? '') as String,
      subject: (data['subject'] ?? 'General') as String,
      semester: (data['semester'] ?? 'All') as String,
      content: (data['content'] ?? '') as String,
      link: data['link'] as String?,
      authorUid: (data['authorUid'] ?? '') as String,
      authorName: (data['authorName'] ?? 'Student') as String,
      emailDomain: (data['emailDomain'] ?? '') as String,
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }

  JsonMap toFirestore() {
    return {
      'title': title.trim(),
      'subject': subject.trim(),
      'semester': semester.trim(),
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
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference get _collection => _firestore.collection('resources');

  String _currentDomain() {
    final email = _auth.currentUser?.email?.toLowerCase().trim() ?? '';
    if (!email.contains('@')) {
      throw StateError('Authenticated university email is required.');
    }
    return email.split('@')[1];
  }

  Stream<List<CampusResource>> watchCampusResources({String? subjectFilter}) {
    final domain = _currentDomain();
    Query query = _collection
        .where('emailDomain', isEqualTo: domain)
        .orderBy('createdAt', descending: true);

    if (subjectFilter != null &&
        subjectFilter.isNotEmpty &&
        subjectFilter != 'All') {
      query = query.where('subject', isEqualTo: subjectFilter);
    }

    return query.snapshots().map(
          (snap) => snap.docs.map(CampusResource.fromFirestore).toList(),
        );
  }

  Future<void> addCampusResource({
    required String title,
    required String subject,
    required String semester,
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
      content: content,
      link: link,
      authorUid: user.uid,
      authorName: user.displayName ?? user.email!.split('@')[0],
      emailDomain: domain,
      createdAt: DateTime.now(),
    );

    await _collection.add(resource.toFirestore());
  }

  Future<void> deleteCampusResource(String resourceId) async {
    await _collection.doc(resourceId).delete();
  }
}