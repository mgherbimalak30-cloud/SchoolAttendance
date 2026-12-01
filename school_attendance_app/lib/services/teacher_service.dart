import '../models/dashboard_models.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../models/complaint_model.dart';
import '../models/teaching_assignment_model.dart';
import 'api_service.dart';

class TeacherService {
  final ApiService _api = ApiService();

  Future<TeacherDashboardData> getDashboard() async {
    final response = await _api.client.get('/teacher/dashboard');
    return TeacherDashboardData.fromJson(response.data['data']);
  }

  Future<List<TeachingAssignmentModel>> getCourses() async {
    final response = await _api.client.get('/teacher/courses');
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => TeachingAssignmentModel.fromJson(item)).toList();
  }

  Future<List<SessionModel>> getSessions({
    String? startDate,
    String? endDate,
    String? status,
    int? classId,
    int? subjectId,
  }) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;
    if (status != null) queryParams['status'] = status;
    if (classId != null) queryParams['class_id'] = classId;
    if (subjectId != null) queryParams['subject_id'] = subjectId;

    final response = await _api.client.get('/teacher/sessions', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SessionModel.fromJson(item)).toList();
  }

  Future<Map<String, dynamic>> getSessionDetail(int id) async {
    final response = await _api.client.get('/teacher/sessions/$id');
    return response.data['data'];
  }

  Future<List<SessionModel>> getTimetable({String? startDate, String? endDate, String? status}) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;
    if (status != null) queryParams['status'] = status;

    final response = await _api.client.get('/teacher/timetable', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SessionModel.fromJson(item)).toList();
  }

  Future<Map<String, dynamic>> getClassStudents(int classId) async {
    final response = await _api.client.get('/teacher/classes/$classId/students');
    return response.data;
  }

  Future<Map<String, dynamic>> getSessionRoster(int sessionId) async {
    final response = await _api.client.get('/teacher/sessions/$sessionId/roster');
    return response.data;
  }

  Future<Map<String, dynamic>> recordAttendances(int sessionId, List<Map<String, dynamic>> attendances) async {
    final response = await _api.client.post('/teacher/sessions/$sessionId/attendances', data: {
      'attendances': attendances,
    });
    return response.data;
  }

  Future<AttendanceModel> updateAttendance(int recordId, String status, {bool teacherConfirmed = true, String? studentReason}) async {
    final response = await _api.client.put('/teacher/attendances/$recordId', data: {
      'status': status,
      'teacher_confirmed': teacherConfirmed,
      if (studentReason != null) 'student_reason': studentReason,
    });
    return AttendanceModel.fromJson(response.data['data']);
  }

  Future<List<AttendanceModel>> getAbsenceDeclarations({bool? teacherConfirmed, int? sessionId}) async {
    final queryParams = <String, dynamic>{};
    if (teacherConfirmed != null) queryParams['teacher_confirmed'] = teacherConfirmed ? 1 : 0;
    if (sessionId != null) queryParams['session_id'] = sessionId;

    final response = await _api.client.get('/teacher/absence-declarations', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => AttendanceModel.fromJson(item)).toList();
  }

  Future<AttendanceModel> reviewAbsenceDeclaration(int id, {String? status, bool teacherConfirmed = true, String? teacherComment}) async {
    final response = await _api.client.put('/teacher/absence-declarations/$id/confirm', data: {
      if (status != null) 'status': status,
      'teacher_confirmed': teacherConfirmed,
      if (teacherComment != null) 'teacher_comment': teacherComment,
    });
    return AttendanceModel.fromJson(response.data['data']);
  }

  Future<List<ComplaintModel>> getComplaints({String? status}) async {
    final queryParams = <String, dynamic>{};
    if (status != null) queryParams['status'] = status;

    final response = await _api.client.get('/teacher/complaints', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => ComplaintModel.fromJson(item)).toList();
  }

  Future<ComplaintModel> getComplaintDetail(int id) async {
    final response = await _api.client.get('/teacher/complaints/$id');
    return ComplaintModel.fromJson(response.data['data']);
  }

  Future<ComplaintModel> reviewComplaint(int id, String teacherComment, {String? status}) async {
    final response = await _api.client.put('/teacher/complaints/$id/comment', data: {
      'teacher_comment': teacherComment,
      if (status != null) 'status': status,
    });
    return ComplaintModel.fromJson(response.data['data']);
  }
}
