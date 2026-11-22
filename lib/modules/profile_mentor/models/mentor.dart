class Mentor {
  final String uid;
  final String name;
  final String department;
  final int semester;
  final List<String> subjects;

  const Mentor({
    required this.uid,
    required this.name,
    required this.department,
    required this.semester,
    required this.subjects,
  });

  factory Mentor.fromMap(String uid, Map<String, dynamic> data) {
    return Mentor(
      uid: uid,
      name: data['name'] ?? 'Unknown',
      department: data['department'] ?? '',
      semester: (data['semester'] as num?)?.toInt() ?? 1,
      subjects: List<String>.from(data['subjects'] ?? []),
    );
  }
}