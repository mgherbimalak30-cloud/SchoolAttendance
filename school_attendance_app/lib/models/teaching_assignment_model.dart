import 'subject_model.dart';
import 'school_class_model.dart';

class TeachingAssignmentModel {
  final int id;
  final String academicYear;
  final SubjectModel? subject;
  final SchoolClassModel? schoolClass;
  final Map<String, dynamic>? teacher;
  final int sessionsCount;

  TeachingAssignmentModel({
    required this.id,
    required this.academicYear,
    this.subject,
    this.schoolClass,
    this.teacher,
    this.sessionsCount = 0,
  });

  factory TeachingAssignmentModel.fromJson(Map<String, dynamic> json) {
    return TeachingAssignmentModel(
      id: json['id'] ?? 0,
      academicYear: json['academic_year'] ?? '',
      subject: json['subject'] != null ? SubjectModel.fromJson(json['subject']) : null,
      schoolClass: json['class'] != null ? SchoolClassModel.fromJson(json['class']) : null,
      teacher: json['teacher'],
      sessionsCount: json['sessions_count'] ?? 0,
    );
  }
}
