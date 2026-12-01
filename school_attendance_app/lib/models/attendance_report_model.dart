class StudentReportItem {
  final int studentId;
  final String studentNumber;
  final String name;
  final String email;
  final int totalSessions;
  final int totalRecords;
  final int presents;
  final int absences;
  final int lates;
  final double attendanceRate;
  final String appreciation;

  StudentReportItem({
    required this.studentId,
    required this.studentNumber,
    required this.name,
    required this.email,
    required this.totalSessions,
    required this.totalRecords,
    required this.presents,
    required this.absences,
    required this.lates,
    required this.attendanceRate,
    required this.appreciation,
  });

  factory StudentReportItem.fromJson(Map<String, dynamic> json) {
    return StudentReportItem(
      studentId: json['student_id'] ?? 0,
      studentNumber: json['student_number'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      totalSessions: json['total_sessions'] ?? 0,
      totalRecords: json['total_records'] ?? 0,
      presents: json['presents'] ?? 0,
      absences: json['absences'] ?? 0,
      lates: json['lates'] ?? 0,
      attendanceRate: (json['attendance_rate'] as num?)?.toDouble() ?? 0.0,
      appreciation: json['appreciation'] ?? '',
    );
  }
}

class AttendanceReportSummary {
  final int totalStudents;
  final int totalSessions;
  final int totalRecords;
  final int totalPresents;
  final int totalAbsences;
  final int totalLates;
  final double globalAttendanceRate;

  AttendanceReportSummary({
    required this.totalStudents,
    required this.totalSessions,
    required this.totalRecords,
    required this.totalPresents,
    required this.totalAbsences,
    required this.totalLates,
    required this.globalAttendanceRate,
  });

  factory AttendanceReportSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceReportSummary(
      totalStudents: json['total_students'] ?? 0,
      totalSessions: json['total_sessions'] ?? 0,
      totalRecords: json['total_records'] ?? 0,
      totalPresents: json['total_presents'] ?? 0,
      totalAbsences: json['total_absences'] ?? 0,
      totalLates: json['total_lates'] ?? 0,
      globalAttendanceRate: (json['global_attendance_rate'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AttendanceReportData {
  final String schoolName;
  final String generatedAt;
  final String generatedAtFormatted;
  final String generatedBy;
  final String periodLabel;
  final Map<String, dynamic> classInfo;
  final AttendanceReportSummary summary;
  final List<StudentReportItem> students;

  AttendanceReportData({
    required this.schoolName,
    required this.generatedAt,
    required this.generatedAtFormatted,
    required this.generatedBy,
    required this.periodLabel,
    required this.classInfo,
    required this.summary,
    required this.students,
  });

  factory AttendanceReportData.fromJson(Map<String, dynamic> json) {
    final rawStudents = json['students'] as List? ?? [];
    return AttendanceReportData(
      schoolName: json['school_name'] ?? 'School Attendance',
      generatedAt: json['generated_at'] ?? '',
      generatedAtFormatted: json['generated_at_formatted'] ?? '',
      generatedBy: json['generated_by'] ?? '',
      periodLabel: json['period_label'] ?? '',
      classInfo: json['class'] as Map<String, dynamic>? ?? {},
      summary: AttendanceReportSummary.fromJson(json['summary'] as Map<String, dynamic>? ?? {}),
      students: rawStudents.map((e) => StudentReportItem.fromJson(e)).toList(),
    );
  }

  String get className => classInfo['name'] ?? 'Classe';
  String get classLevel => classInfo['level'] ?? '';
  String get academicYear => classInfo['academic_year'] ?? '';
}
