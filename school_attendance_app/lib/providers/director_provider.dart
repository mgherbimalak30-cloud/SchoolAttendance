import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../models/subject_model.dart';
import '../models/school_class_model.dart';
import '../models/session_model.dart';
import '../models/complaint_model.dart';
import '../models/audit_log_model.dart';
import '../services/director_service.dart';
import '../services/api_service.dart';

class DirectorProvider extends ChangeNotifier {
  final DirectorService _directorService = DirectorService();

  DirectorDashboardData? _dashboardData;
  List<dynamic> _students = [];
  List<dynamic> _teachers = [];
  List<SubjectModel> _subjects = [];
  List<SchoolClassModel> _classes = [];
  List<SessionModel> _sessions = [];
  List<SessionModel> _timetable = [];
  List<dynamic> _assignments = [];
  List<ComplaintModel> _complaints = [];
  List<AuditLogModel> _auditLogs = [];

  // État de navigation de l'espace Direction
  int _selectedNavIndex = 0;
  int _usersSubTabIndex = 0;
  int _pedagogySubTabIndex = 0;

  bool _isLoading = false;
  String? _errorMessage;

  DirectorDashboardData? get dashboardData => _dashboardData;
  List<dynamic> get students => _students;
  List<dynamic> get teachers => _teachers;
  List<SubjectModel> get subjects => _subjects;
  List<SchoolClassModel> get classes => _classes;
  List<SessionModel> get sessions => _sessions;
  List<SessionModel> get timetable => _timetable;
  List<dynamic> get assignments => _assignments;
  List<ComplaintModel> get complaints => _complaints;
  List<AuditLogModel> get auditLogs => _auditLogs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get selectedNavIndex => _selectedNavIndex;
  int get usersSubTabIndex => _usersSubTabIndex;
  int get pedagogySubTabIndex => _pedagogySubTabIndex;

  void setNavIndex(int index, {int subTab = 0}) {
    _selectedNavIndex = index;
    if (index == 1) _usersSubTabIndex = subTab;
    if (index == 2) _pedagogySubTabIndex = subTab;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _dashboardData = await _directorService.getDashboard();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─── ÉTUDIANTS ───────────────────────────────────────────────────────────────

  Future<void> loadStudents({String? search, int? classId, bool? isActive}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _students = await _directorService.getStudents(search: search, classId: classId, isActive: isActive);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createStudent(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _directorService.createStudent(data);
      await loadStudents();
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

  Future<bool> updateStudent(int id, Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _directorService.updateStudent(id, data);
      await loadStudents();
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

  Future<bool> toggleStudentStatus(int id) async {
    try {
      final newStatus = await _directorService.toggleStudentStatus(id);
      final idx = _students.indexWhere((s) => s['id'] == id || s['user']?['id'] == id);
      if (idx != -1) {
        final s = Map<String, dynamic>.from(_students[idx] as Map);
        if (s.containsKey('user')) {
          final u = Map<String, dynamic>.from(s['user'] as Map);
          u['is_active'] = newStatus;
          s['user'] = u;
        } else {
          s['is_active'] = newStatus;
        }
        _students[idx] = s;
        notifyListeners();
      }
      return newStatus;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // ─── ENSEIGNANTS ──────────────────────────────────────────────────────────────

  Future<void> loadTeachers({String? search, bool? isActive}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _teachers = await _directorService.getTeachers(search: search, isActive: isActive);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createTeacher(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _directorService.createTeacher(data);
      await loadTeachers();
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

  Future<bool> updateTeacher(int id, Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _directorService.updateTeacher(id, data);
      await loadTeachers();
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

  Future<bool> toggleTeacherStatus(int id) async {
    try {
      final newStatus = await _directorService.toggleTeacherStatus(id);
      final idx = _teachers.indexWhere((t) => t['id'] == id || t['user']?['id'] == id);
      if (idx != -1) {
        final t = Map<String, dynamic>.from(_teachers[idx] as Map);
        if (t.containsKey('user')) {
          final u = Map<String, dynamic>.from(t['user'] as Map);
          u['is_active'] = newStatus;
          t['user'] = u;
        } else {
          t['is_active'] = newStatus;
        }
        _teachers[idx] = t;
        notifyListeners();
      }
      return newStatus;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // ─── MATIÈRES ─────────────────────────────────────────────────────────────────

  Future<void> loadSubjects() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _subjects = await _directorService.getSubjects();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createSubject(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final subject = await _directorService.createSubject(data);
      _subjects = [..._subjects, subject];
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

  Future<bool> updateSubject(int id, Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final subject = await _directorService.updateSubject(id, data);
      _subjects = _subjects.map((s) => s.id == id ? subject : s).toList();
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

  Future<bool> deleteSubject(int id) async {
    try {
      await _directorService.deleteSubject(id);
      _subjects = _subjects.where((s) => s.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // ─── CLASSES ──────────────────────────────────────────────────────────────────

  Future<void> loadClasses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _classes = await _directorService.getClasses();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createClass(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final schoolClass = await _directorService.createClass(data);
      _classes = [..._classes, schoolClass];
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

  Future<bool> updateClass(int id, Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _directorService.updateClass(id, data);
      _classes = _classes.map((c) => c.id == id ? updated : c).toList();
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

  Future<bool> deleteClass(int id) async {
    try {
      await _directorService.deleteClass(id);
      _classes = _classes.where((c) => c.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // ─── SÉANCES & EMPLOI DU TEMPS ───────────────────────────────────────────────

  Future<void> loadSessions({String? date, String? status, int? classId, int? teacherId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _sessions = await _directorService.getSessions(date: date, status: status, classId: classId, teacherId: teacherId);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTimetable({String? startDate, String? endDate, int? classId, int? teacherId, String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _timetable = await _directorService.getTimetable(
        startDate: startDate,
        endDate: endDate,
        classId: classId,
        teacherId: teacherId,
        status: status,
      );
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createSession(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final session = await _directorService.createSession(data);
      _sessions = [session, ..._sessions];
      _timetable = [..._timetable, session];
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

  Future<bool> updateSession(int id, Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _directorService.updateSession(id, data);
      _sessions = _sessions.map((s) => s.id == id ? updated : s).toList();
      _timetable = _timetable.map((s) => s.id == id ? updated : s).toList();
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

  Future<bool> deleteSession(int id) async {
    try {
      await _directorService.deleteSession(id);
      _sessions = _sessions.where((s) => s.id != id).toList();
      _timetable = _timetable.where((s) => s.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelSession(int id) async {
    try {
      final updated = await _directorService.cancelSession(id);
      _sessions = _sessions.map((s) => s.id == id ? updated : s).toList();
      _timetable = _timetable.map((s) => s.id == id ? updated : s).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<String?> duplicateWeekTimetable({
    required String sourceWeekStart,
    int weeksCount = 1,
    int? classId,
    int? teacherId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final msg = await _directorService.duplicateWeekTimetable(
        sourceWeekStart: sourceWeekStart,
        weeksCount: weeksCount,
        classId: classId,
        teacherId: teacherId,
      );
      _isLoading = false;
      notifyListeners();
      return msg;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // ─── INSCRIPTIONS D'ÉTUDIANTS & DÉTAIL CLASSE ────────────────────────────────

  Future<Map<String, dynamic>?> getClassDetail(int id) async {
    try {
      return await _directorService.getClassDetail(id);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return null;
    }
  }

  Future<List<dynamic>> getClassStudents(int classId, {String? search}) async {
    try {
      return await _directorService.getClassStudents(classId, search: search);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return [];
    }
  }

  Future<List<dynamic>> getUnassignedStudents({int? classId, String? search, bool onlyWithoutClass = false}) async {
    try {
      return await _directorService.getUnassignedStudents(
        classId: classId,
        search: search,
        onlyWithoutClass: onlyWithoutClass,
      );
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return [];
    }
  }

  Future<String?> assignStudentsToClass(int classId, List<int> studentIds, {String? academicYear}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await _directorService.assignStudentsToClass(classId, studentIds, academicYear: academicYear);
      await Future.wait([loadClasses(), loadStudents()]);
      _isLoading = false;
      notifyListeners();
      return res['message']?.toString() ?? 'Étudiants affectés avec succès.';
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> enrollMultipleStudents(int classId, List<int> studentIds, {String? academicYear}) async {
    final msg = await assignStudentsToClass(classId, studentIds, academicYear: academicYear);
    return msg != null;
  }

  Future<String?> transferStudentClass(int studentId, int targetClassId, {String? academicYear}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final msg = await _directorService.transferStudentClass(studentId, targetClassId, academicYear: academicYear);
      await Future.wait([loadClasses(), loadStudents()]);
      _isLoading = false;
      notifyListeners();
      return msg;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> removeStudentFromClass(int classId, int studentId) async {
    try {
      await _directorService.removeStudentFromClass(classId, studentId);
      await Future.wait([loadClasses(), loadStudents()]);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeEnrollment(int enrollmentId, int classId) async {
    try {
      await _directorService.removeEnrollment(enrollmentId);
      await Future.wait([loadClasses(), loadStudents()]);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // ─── AFFECTATIONS PÉDAGOGIQUES ───────────────────────────────────────────────

  Future<void> loadAssignments({int? classId, int? teacherId, int? subjectId}) async {
    try {
      _assignments = await _directorService.getAssignments(classId: classId, teacherId: teacherId, subjectId: subjectId);
      notifyListeners();
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
    }
  }

  Future<bool> createAssignment(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final assignment = await _directorService.createAssignment(data);
      _assignments = [..._assignments, assignment];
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

  Future<bool> deleteAssignment(int id) async {
    try {
      await _directorService.deleteAssignment(id);
      _assignments = _assignments.where((a) => a['id'] != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // ─── RÉCLAMATIONS ─────────────────────────────────────────────────────────────

  Future<void> loadComplaints({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _complaints = await _directorService.getComplaints(status: status);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> decideComplaint(int id, String status, String directorDecision) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _directorService.decideComplaint(id, status, directorDecision);
      _complaints = _complaints.map((c) => c.id == id ? updated : c).toList();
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

  // ─── AUDIT LOGS ───────────────────────────────────────────────────────────────

  Future<void> loadAuditLogs({String? action, String? entityType}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _auditLogs = await _directorService.getAuditLogs(action: action, entityType: entityType);
    } catch (e) {
      _errorMessage = ApiService().extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
