class Mentor {
  final String uid;
  final String name;
  final String department;
  final int semester;
  final List<String> subjects;
  final bool hidden;
  final int matchScore;

  const Mentor({
    required this.uid,
    required this.name,
    required this.department,
    required this.semester,
    required this.subjects,
    this.hidden = false,
    this.matchScore = 0,
  });

  factory Mentor.fromMap(String uid, Map<String, dynamic> data) {
    return Mentor(
      uid: uid,
      name: data['name'] ?? 'Unknown',
      department: data['department'] ?? '',
      semester: (data['semester'] as num?)?.toInt() ?? 1,
      subjects: List<String>.from(data['subjects'] ?? []),
      hidden: data['hideFromMentors'] == true,
    );
  }

  Mentor withScore(int score) {
    return Mentor(
      uid: uid,
      name: name,
      department: department,
      semester: semester,
      subjects: subjects,
      hidden: hidden,
      matchScore: score,
    );
  }
}
