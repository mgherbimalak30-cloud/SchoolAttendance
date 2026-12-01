import 'subject_model.dart';
import 'school_class_model.dart';

class SessionModel {
  final int id;
  final String date;
  final String startTime;
  final String endTime;
  final String room;
  final String status;
  final SubjectModel? subject;
  final SchoolClassModel? schoolClass;
  final Map<String, dynamic>? teacher;

  SessionModel({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.status,
    this.subject,
    this.schoolClass,
    this.teacher,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json['id'] ?? 0,
      date: json['date'] ?? json['session_date'] ?? '',
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'] ?? '',
      room: json['room'] ?? '',
      status: json['status'] ?? 'PLANIFIEE',
      subject: json['subject'] != null ? SubjectModel.fromJson(json['subject']) : null,
      schoolClass: json['class'] != null ? SchoolClassModel.fromJson(json['class']) : null,
      teacher: json['teacher'],
    );
  }

  bool get isCompleted => status == 'EFFECTUEE';
  bool get isPlanned => status == 'PLANIFIEE';
  bool get isCancelled => status == 'ANNULEE';

  String get teacherName => teacher?['name'] ?? 'Enseignant non spécifié';
}
