import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../models/complaint_model.dart';
import '../models/teaching_assignment_model.dart';
import '../models/teacher_class_model.dart';
import '../models/school_class_model.dart';
import '../models/subject_model.dart';
import '../services/teacher_service.dart';
import '../services/api_service.dart';

class TeacherProvider extends ChangeNotifier {
  final TeacherService _teacherService = TeacherService();

  int _selectedNavIndex = 0;
  TeacherDashboardData? _dashboardData;
  List<TeachingAssignmentModel> _courses = [];
  List<SessionModel> _sessions = [];
  Map<String, dynamic>? _sessionDetail;
  Map<String, dynamic>? _rosterData;
  List<AttendanceModel> _declarations = [];
  List<ComplaintModel> _complaints = [];
  final Map<int, List<ClassStudentModel>> _classStudentsMap = {};
  final Map<int, bool> _loadingClassStudents = {};

  bool _isLoading = false;
  String? _errorMessage;

  int get selectedNavIndex => _selectedNavIndex;
  TeacherDashboardData? get dashboardData => _dashboardData;
  List<TeachingAssignmentModel> get courses => _courses;
  List<SessionModel> get sessions => _sessions;
  Map<String, dynamic>? get sessionDetail => _sessionDetail;
  Map<String, dynamic>? get rosterData => _rosterData;
  List<AttendanceModel> get declarations => _declarations;
  List<ComplaintModel> get complaints => _complaints;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setNavIndex(int index) {
    _selectedNavIndex = index;
    notifyListeners();
  }

  List<ClassStudentModel>? getClassStudents(int classId) => _classStudentsMap[classId];
  bool isClassStudentsLoading(int classId) => _loadingClassStudents[classId] ?? false;

  /// Liste des classes distinctes affectées à l'enseignant, regroupées par classe
  List<TeacherClassSummary> get teacherClasses {
    final Map<int, _TeacherClassAccumulator> map = {};
    for (final course in courses) {
      final sc = course.schoolClass;
      if (sc == null) continue;
      if (!map.containsKey(sc.id)) {
        map[sc.id] = _TeacherClassAccumulator(
          schoolClass: sc,
          subjects: [],
          assignments: [],
          totalSessionsCount: 0,
        );
      }
      final acc = map[sc.id]!;
      if (course.subject != null && !acc.subjects.any((s) => s.id == course.subject!.id)) {
        acc.subjects.add(course.subject!);
      }
      acc.assignments.add(course);
      acc.totalSessionsCount += course.sessionsCount;
    }
    return map.values.map((a) => TeacherClassSummary(
      schoolClass: a.schoolClass,
      subjects: a.subjects,
      assignments: a.assignments,
      totalSessionsCount: a.totalSessionsCount,
    )).toList();
  }

  Future<List<ClassStudentModel>> loadClassStudents(int classId) async {
    _loadingClassStudents[classId] = true;
    notifyListeners();

    try {
      final res = await _teacherService.getClassStudents(classId);
      final rawList = res['data'] as List? ?? [];
      final students = rawList.map((e) => ClassStudentModel.fromJson(e)).toList();
      _classStudentsMap[classId] = students;
      return students;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      return [];
    } finally {
      _loadingClassStudents[classId] = false;
      notifyListeners();
    }
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _dashboardData = await _teacherService.getDashboard();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCourses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _courses = await _teacherService.getCourses();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSessions({String? status, String? startDate, String? endDate}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await _teacherService.getSessions(status: status, startDate: startDate, endDate: endDate);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSessionRoster(int sessionId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _rosterData = await _teacherService.getSessionRoster(sessionId);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> recordAttendances(int sessionId, List<Map<String, dynamic>> attendances) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _teacherService.recordAttendances(sessionId, attendances);
      await loadSessionRoster(sessionId);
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

  Future<bool> updateAttendance(int recordId, String status, {bool teacherConfirmed = true, String? reason}) async {
    try {
      await _teacherService.updateAttendance(recordId, status, teacherConfirmed: teacherConfirmed, studentReason: reason);
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> loadAbsenceDeclarations({bool? teacherConfirmed}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _declarations = await _teacherService.getAbsenceDeclarations(teacherConfirmed: teacherConfirmed);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> reviewAbsenceDeclaration(int id, {String? status, bool teacherConfirmed = true, String? comment}) async {
    try {
      await _teacherService.reviewAbsenceDeclaration(id, status: status, teacherConfirmed: teacherConfirmed, teacherComment: comment);
      await loadAbsenceDeclarations();
      await loadDashboard();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> loadComplaints({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _complaints = await _teacherService.getComplaints(status: status);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> reviewComplaint(int id, String teacherComment, {String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _teacherService.reviewComplaint(id, teacherComment, status: status);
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
}

class _TeacherClassAccumulator {
  final SchoolClassModel schoolClass;
  final List<SubjectModel> subjects;
  final List<TeachingAssignmentModel> assignments;
  int totalSessionsCount;

  _TeacherClassAccumulator({
    required this.schoolClass,
    required this.subjects,
    required this.assignments,
    required this.totalSessionsCount,
  });
}
