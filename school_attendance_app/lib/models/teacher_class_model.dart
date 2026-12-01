import 'school_class_model.dart';
import 'subject_model.dart';
import 'teaching_assignment_model.dart';

class ClassStudentModel {
  final int id;
  final String studentNumber;
  final String name;
  final String email;
  final String? phone;
  final String? birthDate;
  final String? enrollmentDate;

  ClassStudentModel({
    required this.id,
    required this.studentNumber,
    required this.name,
    required this.email,
    this.phone,
    this.birthDate,
    this.enrollmentDate,
  });

  factory ClassStudentModel.fromJson(Map<String, dynamic> json) {
    return ClassStudentModel(
      id: json['id'] ?? 0,
      studentNumber: json['student_number'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      birthDate: json['birth_date'],
      enrollmentDate: json['enrollment_date'],
    );
  }
}

class TeacherClassSummary {
  final SchoolClassModel schoolClass;
  final List<SubjectModel> subjects;
  final List<TeachingAssignmentModel> assignments;
  final int totalSessionsCount;

  TeacherClassSummary({
    required this.schoolClass,
    required this.subjects,
    required this.assignments,
    required this.totalSessionsCount,
  });

  int get id => schoolClass.id;
  String get name => schoolClass.name;
  String get level => schoolClass.level;
  String get academicYear => schoolClass.academicYear;
  int get studentsCount => schoolClass.activeStudentsCount ?? 0;
}
