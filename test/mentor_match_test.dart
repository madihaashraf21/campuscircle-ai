import 'package:campuscircle_ai/modules/profile_mentor/models/mentor.dart';
import 'package:campuscircle_ai/modules/profile_mentor/services/mentorship_service.dart';
import 'package:flutter_test/flutter_test.dart';

Mentor mentor({
  String department = 'CS',
  int semester = 6,
  List<String> subjects = const ['DSA', 'OOP'],
}) =>
    Mentor(
      uid: 'm1',
      name: 'Senior',
      department: department,
      semester: semester,
      subjects: subjects,
    );

void main() {
  group('Mentor match score', () {
    test('same department, good gap and all subjects common gives 100', () {
      final score = MentorshipService.matchScore(
        myDepartment: 'CS',
        mySemester: 3,
        mySubjects: ['DSA', 'OOP'],
        mentor: mentor(),
      );
      expect(score, 100);
    });

    test('department and subjects are compared without capital letters', () {
      final score = MentorshipService.matchScore(
        myDepartment: ' cs ',
        mySemester: 3,
        mySubjects: ['dsa', 'oop'],
        mentor: mentor(),
      );
      expect(score, 100);
    });

    test('a senior only 1 semester ahead gets half of the semester points', () {
      final score = MentorshipService.matchScore(
        myDepartment: 'CS',
        mySemester: 5,
        mySubjects: ['DSA', 'OOP'],
        mentor: mentor(),
      );
      expect(score, 40 + 15 + 30);
    });

    test('a mentor in a lower semester gets no semester points', () {
      final score = MentorshipService.matchScore(
        myDepartment: 'EE',
        mySemester: 7,
        mySubjects: const [],
        mentor: mentor(),
      );
      expect(score, 0);
    });

    test('half the subjects common gives half the subject points', () {
      final score = MentorshipService.matchScore(
        myDepartment: 'EE',
        mySemester: 3,
        mySubjects: ['DSA', 'Physics'],
        mentor: mentor(),
      );
      expect(score, 30 + 15);
    });
  });
}
