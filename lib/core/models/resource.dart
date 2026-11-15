class Resource {
  final int? id;
  final String title;
  final String subject;
  final int semester;
  final String category; // 'Notes' or 'Past Paper'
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

  Resource copyWith({
    int? id,
    String? title,
    String? subject,
    int? semester,
    String? category,
    String? description,
    bool? isBookmarked,
    DateTime? createdAt,
  }) {
    return Resource(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      semester: semester ?? this.semester,
      category: category ?? this.category,
      description: description ?? this.description,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'subject': subject,
      'semester': semester,
      'category': category,
      'description': description,
      'is_bookmarked': isBookmarked ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Resource.fromMap(Map<String, Object?> map) {
    return Resource(
      id: map['id'] as int?,
      title: map['title'] as String,
      subject: map['subject'] as String,
      semester: map['semester'] as int,
      category: map['category'] as String,
      description: (map['description'] as String?) ?? '',
      isBookmarked: (map['is_bookmarked'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}