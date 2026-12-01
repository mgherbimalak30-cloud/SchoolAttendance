import 'package:dio/dio.dart';
import '../models/dashboard_models.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../models/complaint_model.dart';
import 'api_service.dart';

class StudentService {
  final ApiService _api = ApiService();

  Future<StudentDashboardData> getDashboard() async {
    final response = await _api.client.get('/student/dashboard');
    return StudentDashboardData.fromJson(response.data['data']);
  }

  Future<List<SessionModel>> getTimetable({String? startDate, String? endDate, String? status}) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;
    if (status != null) queryParams['status'] = status;

    final response = await _api.client.get('/student/timetable', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => SessionModel.fromJson(item)).toList();
  }

  Future<Map<String, dynamic>> getAttendances({
    String? status,
    String? justificationStatus,
    String? startDate,
    String? endDate,
    int? subjectId,
  }) async {
    final queryParams = <String, dynamic>{};
    if (status != null) queryParams['status'] = status;
    if (justificationStatus != null) queryParams['justification_status'] = justificationStatus;
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;
    if (subjectId != null) queryParams['subject_id'] = subjectId;

    final response = await _api.client.get('/student/attendances', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    final records = rawList.map((item) => AttendanceModel.fromJson(item)).toList();

    return {
      'summary': response.data['summary'] ?? {},
      'records': records,
    };
  }

  Future<AttendanceModel> declareAbsence(int sessionId, String reason) async {
    final response = await _api.client.post('/student/absences/declare', data: {
      'session_id': sessionId,
      'reason': reason,
    });
    return AttendanceModel.fromJson(response.data['data']);
  }

  Future<ComplaintModel> submitComplaint({
    required int attendanceRecordId,
    required String subject,
    required String description,
    String? filePath,
  }) async {
    if (filePath != null && filePath.isNotEmpty) {
      final fileName = filePath.split('/').last.split('\\').last;
      final formData = FormData.fromMap({
        'attendance_record_id': attendanceRecordId,
        'subject': subject,
        'description': description,
        'attachment': await MultipartFile.fromFile(filePath, filename: fileName),
      });

      final response = await _api.client.post('/student/complaints', data: formData);
      return ComplaintModel.fromJson(response.data['data']);
    } else {
      final response = await _api.client.post('/student/complaints', data: {
        'attendance_record_id': attendanceRecordId,
        'subject': subject,
        'description': description,
      });
      return ComplaintModel.fromJson(response.data['data']);
    }
  }

  Future<List<ComplaintModel>> getComplaints({String? status}) async {
    final queryParams = <String, dynamic>{};
    if (status != null) queryParams['status'] = status;

    final response = await _api.client.get('/student/complaints', queryParameters: queryParams);
    final rawList = response.data['data'] as List? ?? [];
    return rawList.map((item) => ComplaintModel.fromJson(item)).toList();
  }

  Future<ComplaintModel> getComplaintDetail(int id) async {
    final response = await _api.client.get('/student/complaints/$id');
    return ComplaintModel.fromJson(response.data['data']);
  }
}
