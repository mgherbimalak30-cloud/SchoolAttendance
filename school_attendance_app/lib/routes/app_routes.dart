class AppRoutes {
  // Auth
  static const String login = '/login';

  // Student
  static const String studentDashboard = '/student/dashboard';
  static const String studentTimetable = '/student/timetable';
  static const String studentAttendances = '/student/attendances';
  static const String studentDeclareAbsence = '/student/declare-absence';
  static const String studentComplaints = '/student/complaints';
  static const String studentSubmitComplaint = '/student/submit-complaint';
  static const String studentComplaintDetail = '/student/complaint-detail';

  // Teacher
  static const String teacherDashboard = '/teacher/dashboard';
  static const String teacherClasses = '/teacher/classes';
  static const String teacherCourses = '/teacher/courses';
  static const String teacherSessions = '/teacher/sessions';
  static const String teacherRoster = '/teacher/roster';
  static const String teacherAttendanceTaking = '/teacher/attendance-taking';
  static const String teacherDeclarations = '/teacher/declarations';
  static const String teacherComplaints = '/teacher/complaints';
  static const String teacherComplaintDetail = '/teacher/complaint-detail';

  // Director
  static const String directorDashboard = '/director/dashboard';
  static const String directorStudents = '/director/students';
  static const String directorStudentForm = '/director/student-form';
  static const String directorTeachers = '/director/teachers';
  static const String directorTeacherForm = '/director/teacher-form';
  static const String directorSubjects = '/director/subjects';
  static const String directorClasses = '/director/classes';
  static const String directorSessions = '/director/sessions';
  static const String directorComplaints = '/director/complaints';
  static const String directorComplaintDecision = '/director/complaint-decision';
  static const String directorAuditLogs = '/director/audit-logs';
}
