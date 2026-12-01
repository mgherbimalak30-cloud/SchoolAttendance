import 'session_model.dart';

class StudentDashboardData {
  final Map<String, dynamic> student;
  final Map<String, dynamic> summary;
  final List<SessionModel> upcomingSessions;

  StudentDashboardData({
    required this.student,
    required this.summary,
    required this.upcomingSessions,
  });

  factory StudentDashboardData.fromJson(Map<String, dynamic> json) {
    var rawSessions = json['upcoming_sessions'] as List? ?? [];
    List<SessionModel> sessions = rawSessions
        .map((s) => SessionModel.fromJson(s))
        .toList();

    return StudentDashboardData(
      student: json['student'] ?? {},
      summary: json['summary'] ?? {},
      upcomingSessions: sessions,
    );
  }

  double get attendanceRate =>
      double.tryParse(summary['attendance_rate']?.toString() ?? '100.0') ?? 100.0;
  int get totalRecords => summary['total_records'] ?? 0;
  int get presents => summary['presents'] ?? 0;
  int get absences => summary['absences'] ?? 0;
  int get lates => summary['lates'] ?? 0;
  int get justifiedAbsences => summary['justified_absences'] ?? 0;
  int get pendingJustifications => summary['pending_justifications'] ?? 0;
  int get unjustifiedAbsences => summary['unjustified_absences'] ?? 0;
  int get pendingComplaints => summary['pending_complaints'] ?? 0;
}

class TeacherDashboardData {
  final Map<String, dynamic> teacher;
  final Map<String, dynamic> summary;
  final List<SessionModel> todaySessions;

  TeacherDashboardData({
    required this.teacher,
    required this.summary,
    required this.todaySessions,
  });

  factory TeacherDashboardData.fromJson(Map<String, dynamic> json) {
    var rawSessions = json['today_sessions'] as List? ?? [];
    List<SessionModel> sessions = rawSessions
        .map((s) => SessionModel.fromJson(s))
        .toList();

    return TeacherDashboardData(
      teacher: json['teacher'] ?? {},
      summary: json['summary'] ?? {},
      todaySessions: sessions,
    );
  }

  int get todaySessionsCount => summary['today_sessions_count'] ?? 0;
  int get totalStudents => summary['total_students'] ?? 0;
  int get totalAbsences => summary['total_absences'] ?? 0;
  int get totalPresents => summary['total_presents'] ?? 0;
  int get totalLates => summary['total_lates'] ?? 0;
  int get pendingAbsenceDeclarations => summary['pending_absence_declarations'] ?? 0;
  int get pendingComplaints => summary['pending_complaints'] ?? 0;
}

class DirectorDashboardData {
  final Map<String, dynamic> kpis;
  final Map<String, dynamic> attendance;
  final Map<String, dynamic> complaints;
  final List<dynamic> statsByClass;
  final List<dynamic> statsBySubject;

  DirectorDashboardData({
    required this.kpis,
    required this.attendance,
    required this.complaints,
    required this.statsByClass,
    required this.statsBySubject,
  });

  factory DirectorDashboardData.fromJson(Map<String, dynamic> json) {
    return DirectorDashboardData(
      kpis: json['kpis'] ?? {},
      attendance: json['attendance'] ?? {},
      complaints: json['complaints'] ?? {},
      statsByClass: json['stats_by_class'] as List? ?? [],
      statsBySubject: json['stats_by_subject'] as List? ?? [],
    );
  }

  int get totalStudents => kpis['total_students'] ?? 0;
  int get totalTeachers => kpis['total_teachers'] ?? 0;
  int get totalClasses => kpis['total_classes'] ?? 0;
  int get totalSubjects => kpis['total_subjects'] ?? 0;
  int get totalSessions => kpis['total_sessions'] ?? 0;
  int get completedSessions => kpis['completed_sessions'] ?? 0;
  int get plannedSessions => kpis['planned_sessions'] ?? 0;

  double get globalAttendanceRate =>
      double.tryParse(attendance['global_attendance_rate']?.toString() ?? '100.0') ?? 100.0;
  int get presents => attendance['presents'] ?? 0;
  int get absences => attendance['absences'] ?? 0;
  int get lates => attendance['lates'] ?? 0;
  int get justifiedAbsences => attendance['justified_absences'] ?? 0;
  int get pendingJustifications => attendance['pending_justifications'] ?? 0;

  int get totalComplaints => complaints['total'] ?? 0;
  int get pendingComplaints => complaints['pending'] ?? 0;
  int get acceptedComplaints => complaints['accepted'] ?? 0;
  int get refusedComplaints => complaints['refused'] ?? 0;
}
