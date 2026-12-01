import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../models/complaint_model.dart';
import '../services/student_service.dart';
import '../services/api_service.dart';

class StudentProvider extends ChangeNotifier {
  final StudentService _studentService = StudentService();

  StudentDashboardData? _dashboardData;
  List<SessionModel> _timetable = [];
  List<AttendanceModel> _attendances = [];
  Map<String, dynamic> _attendanceSummary = {};
  List<ComplaintModel> _complaints = [];

  bool _isLoading = false;
  String? _errorMessage;

  StudentDashboardData? get dashboardData => _dashboardData;
  List<SessionModel> get timetable => _timetable;
  List<AttendanceModel> get attendances => _attendances;
  Map<String, dynamic> get attendanceSummary => _attendanceSummary;
  List<ComplaintModel> get complaints => _complaints;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _dashboardData = await _studentService.getDashboard();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTimetable({String? startDate, String? endDate, String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _timetable = await _studentService.getTimetable(startDate: startDate, endDate: endDate, status: status);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAttendances({String? status, String? justificationStatus, int? subjectId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _studentService.getAttendances(
        status: status,
        justificationStatus: justificationStatus,
        subjectId: subjectId,
      );
      _attendanceSummary = res['summary'];
      _attendances = res['records'];
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> declareAbsence(int sessionId, String reason) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _studentService.declareAbsence(sessionId, reason);
      await loadDashboard();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitComplaint({
    required int attendanceRecordId,
    required String subject,
    required String description,
    String? filePath,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _studentService.submitComplaint(
        attendanceRecordId: attendanceRecordId,
        subject: subject,
        description: description,
        filePath: filePath,
      );
      await loadComplaints();
      await loadDashboard();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadComplaints({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _complaints = await _studentService.getComplaints(status: status);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
