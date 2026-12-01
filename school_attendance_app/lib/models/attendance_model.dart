import 'session_model.dart';

class AttendanceModel {
  final int id;
  final String status; // PRESENT, ABSENT, RETARD
  final bool declaredByStudent;
  final String justificationStatus; // AUCUN, EN_ATTENTE, JUSTIFIEE, NON_JUSTIFIEE
  final bool teacherConfirmed;
  final String? studentReason;
  final SessionModel? session;
  final Map<String, dynamic>? complaint;
  final Map<String, dynamic>? student;
  final String? createdAt;

  AttendanceModel({
    required this.id,
    required this.status,
    required this.declaredByStudent,
    required this.justificationStatus,
    required this.teacherConfirmed,
    this.studentReason,
    this.session,
    this.complaint,
    this.student,
    this.createdAt,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] ?? 0,
      status: json['status'] ?? 'PRESENT',
      declaredByStudent: json['declared_by_student'] == true || json['declared_by_student'] == 1,
      justificationStatus: json['justification_status'] ?? 'AUCUN',
      teacherConfirmed: json['teacher_confirmed'] == true || json['teacher_confirmed'] == 1,
      studentReason: json['student_reason'],
      session: json['session'] != null ? SessionModel.fromJson(json['session']) : null,
      complaint: json['complaint'],
      student: json['student'],
      createdAt: json['created_at'],
    );
  }

  bool get isPresent => status == 'PRESENT';
  bool get isAbsent => status == 'ABSENT';
  bool get isLate => status == 'RETARD';

  bool get hasComplaint => complaint != null;
  String? get complaintStatus => complaint?['status'];

  String get statusDisplay {
    switch (status) {
      case 'PRESENT':
        return 'Présent';
      case 'ABSENT':
        return 'Absent';
      case 'RETARD':
        return 'En retard';
      default:
        return status;
    }
  }

  String get justificationDisplay {
    switch (justificationStatus) {
      case 'JUSTIFIEE':
        return 'Justifiée';
      case 'EN_ATTENTE':
        return 'En attente';
      case 'NON_JUSTIFIEE':
        return 'Non justifiée';
      case 'AUCUN':
      default:
        return 'Aucun justificatif';
    }
  }
}
