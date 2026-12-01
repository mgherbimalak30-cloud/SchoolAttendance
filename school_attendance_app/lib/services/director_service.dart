import '../models/dashboard_models.dart';
import '../models/subject_model.dart';
import '../models/school_class_model.dart';
import '../models/session_model.dart';
import '../models/complaint_model.dart';
import '../models/audit_log_model.dart';
import 'api_service.dart';

class DirectorService {
  final ApiService _api = ApiService();

  Future<DirectorDashboardData> getDashboard() async {
    final response = await _api.client.get('/director/dashboard');
    return DirectorDashboardData.fromJson(response.data['data']);
  }

  // --- ÉTUDIANTS ---
  Future<List<dynamic>> getStudents({String? search, int? classId, bool? isActive}) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (classId != null) queryParams['class_id'] = classId;
    if (isActive != null) queryParams['is_active'] = isActive ? 1 : 0;

    final response = await _api.client.get('/director/students', queryParameters: queryParams);
    return response.data['data'] as List? ?? [];
  }

  Future<Map<String, dynamic>> getStudentDetail(int id) async {
    final response = await _api.client.get('/director/students/$id');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> createStudent(Map<String, dynamic> data) async {
    final response = await _api.client.post('/director/students', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> updateStudent(int id, Map<String, dynamic> data) async {
    final response = await _api.client.put('/director/students/$id', data: data);
    return response.data;
  }

  Future<bool> toggleStudentStatus(int id) async {
    final response = await _api.client.patch('/director/students/$id/toggle-status');
    return response.data['data']['is_active'] == true;
  }

  // --- ENSEIGNANTS ---
  Future<List<dynamic>> getTeachers({String? search, bool? isActive}) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (isActive != null) queryParams['is_active'] = isActive ? 1 : 0;

    final response = await _api.client.get('/director/teachers', queryParameters: queryParams);
    return response.data['data'] as List? ?? [];
  }

  Future<Map<String, dynamic>> getTeacherDetail(int id) async {
    final response = await _api.client.get('/director/teachers/$id');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> createTeacher(Map<String, dynamic> data) async {
    final response = await _api.client.post('/director/teachers', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> updateTeacher(int id, Map<String, dynamic> data) async {
    final response = await _api.client.put('/director/teachers/$id', data: data);
    return response.data;
  }

  Future<bool> toggleTeacherStatus(int id) async {
    final response = await _api.client.patch('/director/teachers/$id/toggle-status');
    return response.data['data']['is_active'] == true;
  }

  // --- MATIÈRES ---
  Future<List<SubjectModel>> getSubjects() async {
    final response = await _api.client.get('/director/subjects');
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SubjectModel.fromJson(item)).toList();
  }

  Future<SubjectModel> createSubject(Map<String, dynamic> data) async {
    final response = await _api.client.post('/director/subjects', data: data);
    return SubjectModel.fromJson(response.data['data']);
  }

  Future<SubjectModel> updateSubject(int id, Map<String, dynamic> data) async {
    final response = await _api.client.put('/director/subjects/$id', data: data);
    return SubjectModel.fromJson(response.data['data']);
  }

  Future<void> deleteSubject(int id) async {
    await _api.client.delete('/director/subjects/$id');
  }

  // --- CLASSES ---
  Future<List<SchoolClassModel>> getClasses() async {
    final response = await _api.client.get('/director/classes');
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SchoolClassModel.fromJson(item)).toList();
  }

  Future<Map<String, dynamic>> getClassDetail(int id) async {
    final response = await _api.client.get('/director/classes/$id');
    return response.data['data'];
  }

  Future<SchoolClassModel> createClass(Map<String, dynamic> data) async {
    final response = await _api.client.post('/director/classes', data: data);
    return SchoolClassModel.fromJson(response.data['data']);
  }

  Future<SchoolClassModel> updateClass(int id, Map<String, dynamic> data) async {
    final response = await _api.client.put('/director/classes/$id', data: data);
    return SchoolClassModel.fromJson(response.data['data']);
  }

  Future<void> deleteClass(int id) async {
    await _api.client.delete('/director/classes/$id');
  }

  // --- SÉANCES ---
  Future<List<SessionModel>> getSessions({String? date, String? status, int? classId, int? teacherId}) async {
    final queryParams = <String, dynamic>{};
    if (date != null) queryParams['date'] = date;
    if (status != null) queryParams['status'] = status;
    if (classId != null) queryParams['class_id'] = classId;
    if (teacherId != null) queryParams['teacher_id'] = teacherId;

    final response = await _api.client.get('/director/sessions', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SessionModel.fromJson(item)).toList();
  }

  Future<SessionModel> createSession(Map<String, dynamic> data) async {
    final response = await _api.client.post('/director/sessions', data: data);
    return SessionModel.fromJson(response.data['data']);
  }

  Future<SessionModel> updateSession(int id, Map<String, dynamic> data) async {
    final response = await _api.client.put('/director/sessions/$id', data: data);
    return SessionModel.fromJson(response.data['data']);
  }

  Future<void> deleteSession(int id) async {
    await _api.client.delete('/director/sessions/$id');
  }

  Future<SessionModel> cancelSession(int id) async {
    final response = await _api.client.patch('/director/sessions/$id/cancel');
    return SessionModel.fromJson(response.data['data']);
  }

  Future<List<SessionModel>> getTimetable({String? startDate, String? endDate, int? classId, int? teacherId, String? status}) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;
    if (classId != null) queryParams['class_id'] = classId;
    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (status != null) queryParams['status'] = status;

    final response = await _api.client.get('/director/timetable', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SessionModel.fromJson(item)).toList();
  }

  Future<String> duplicateWeekTimetable({
    required String sourceWeekStart,
    int weeksCount = 1,
    int? classId,
    int? teacherId,
  }) async {
    final response = await _api.client.post('/director/timetable/duplicate-week', data: {
      'source_week_start': sourceWeekStart,
      'weeks_count': weeksCount,
      'class_id': ?classId,
      'teacher_id': ?teacherId,
    });
    return response.data['message']?.toString() ?? 'Semaine dupliquée avec succès.';
  }

  // --- INSCRIPTIONS & AFFECTATIONS ---
  Future<List<dynamic>> getClassStudents(int classId, {String? search}) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.isNotEmpty) queryParams['search'] = search;

    final response = await _api.client.get('/director/classes/$classId/students', queryParameters: queryParams);
    return response.data['data'] as List? ?? [];
  }

  Future<List<dynamic>> getUnassignedStudents({int? classId, String? search, bool onlyWithoutClass = false}) async {
    final queryParams = <String, dynamic>{};
    if (classId != null) queryParams['class_id'] = classId;
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (onlyWithoutClass) queryParams['only_without_class'] = true;

    final response = await _api.client.get('/director/students/unassigned', queryParameters: queryParams);
    return response.data['data'] as List? ?? [];
  }

  Future<Map<String, dynamic>> assignStudentsToClass(int classId, List<int> studentIds, {String? academicYear}) async {
    final response = await _api.client.post('/director/classes/$classId/students', data: {
      'student_ids': studentIds,
      'academic_year': ?academicYear,
    });
    return {
      'message': response.data['message'] ?? 'Étudiants affectés avec succès.',
      'data': response.data['data'] ?? {},
    };
  }

  Future<void> enrollMultipleStudents(int classId, List<int> studentIds, {String? academicYear}) async {
    await assignStudentsToClass(classId, studentIds, academicYear: academicYear);
  }

  Future<String> transferStudentClass(int studentId, int targetClassId, {String? academicYear}) async {
    final response = await _api.client.put('/director/students/$studentId/class', data: {
      'class_id': targetClassId,
      'academic_year': ?academicYear,
    });
    return response.data['message']?.toString() ?? 'Étudiant transféré avec succès.';
  }

  Future<void> removeStudentFromClass(int classId, int studentId) async {
    await _api.client.delete('/director/classes/$classId/students/$studentId');
  }

  Future<void> removeEnrollment(int enrollmentId) async {
    await _api.client.delete('/director/enrollments/$enrollmentId');
  }

  Future<List<dynamic>> getAssignments({int? classId, int? teacherId, int? subjectId}) async {
    final queryParams = <String, dynamic>{};
    if (classId != null) queryParams['class_id'] = classId;
    if (teacherId != null) queryParams['teacher_id'] = teacherId;
    if (subjectId != null) queryParams['subject_id'] = subjectId;

    final response = await _api.client.get('/director/assignments', queryParameters: queryParams);
    return response.data['data'] as List? ?? [];
  }

  Future<Map<String, dynamic>> createAssignment(Map<String, dynamic> data) async {
    final response = await _api.client.post('/director/assignments', data: data);
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<void> deleteAssignment(int id) async {
    await _api.client.delete('/director/assignments/$id');
  }

  // --- RÉCLAMATIONS ---
  Future<List<ComplaintModel>> getComplaints({String? status}) async {
    final queryParams = <String, dynamic>{};
    if (status != null) queryParams['status'] = status;

    final response = await _api.client.get('/director/complaints', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => ComplaintModel.fromJson(item)).toList();
  }

  Future<ComplaintModel> getComplaintDetail(int id) async {
    final response = await _api.client.get('/director/complaints/$id');
    return ComplaintModel.fromJson(response.data['data']);
  }

  Future<ComplaintModel> decideComplaint(int id, String status, String directorDecision) async {
    final response = await _api.client.put('/director/complaints/$id/decision', data: {
      'status': status,
      'director_decision': directorDecision,
    });
    return ComplaintModel.fromJson(response.data['data']);
  }

  // --- AUDIT LOGS ---
  Future<List<AuditLogModel>> getAuditLogs({String? action, String? entityType}) async {
    final queryParams = <String, dynamic>{};
    if (action != null) queryParams['action'] = action;
    if (entityType != null) queryParams['entity_type'] = entityType;

    final response = await _api.client.get('/director/audit-logs', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => AuditLogModel.fromJson(item)).toList();
  }
}
