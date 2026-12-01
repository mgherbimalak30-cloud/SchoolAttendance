import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_attendance_app/models/school_class_model.dart';
import 'package:school_attendance_app/models/subject_model.dart';
import 'package:school_attendance_app/models/session_model.dart';
import 'package:school_attendance_app/providers/director_provider.dart';
import 'package:school_attendance_app/screens/director/director_classes_screen.dart';
import 'package:school_attendance_app/screens/director/director_subjects_screen.dart';
import 'package:school_attendance_app/screens/director/director_sessions_screen.dart';

class MockPedagogyDirectorProvider extends DirectorProvider {
  final List<SchoolClassModel> _mockClasses;
  final List<SubjectModel> _mockSubjects;
  final List<SessionModel> _mockSessions;
  final List<dynamic> _mockTeachers;
  final List<dynamic> _mockClassStudents;
  final List<dynamic> _mockUnassignedStudents;
  List<int> lastAssignedIds = [];
  int? lastAssignedClassId;

  MockPedagogyDirectorProvider({
    List<SchoolClassModel>? classes,
    List<SubjectModel>? subjects,
    List<SessionModel>? sessions,
    List<dynamic>? teachers,
    List<dynamic>? classStudents,
    List<dynamic>? unassignedStudents,
  })  : _mockClasses = classes ?? [],
        _mockSubjects = subjects ?? [],
        _mockSessions = sessions ?? [],
        _mockTeachers = teachers ?? [],
        _mockClassStudents = classStudents ?? [],
        _mockUnassignedStudents = unassignedStudents ?? [];

  @override
  List<SchoolClassModel> get classes => _mockClasses;

  @override
  List<SubjectModel> get subjects => _mockSubjects;

  @override
  List<SessionModel> get sessions => _mockSessions;

  @override
  List<SessionModel> get timetable => _mockSessions;

  @override
  List<dynamic> get teachers => _mockTeachers;

  @override
  Future<void> loadClasses() async {}

  @override
  Future<void> loadSubjects() async {}

  @override
  Future<void> loadStudents({String? search, int? classId, bool? isActive}) async {}

  @override
  Future<void> loadTeachers({String? search, bool? isActive}) async {}

  @override
  Future<void> loadAssignments({int? classId, int? teacherId, int? subjectId}) async {}

  @override
  Future<void> loadSessions({String? date, String? status, int? classId, int? teacherId}) async {}

  @override
  Future<void> loadTimetable({String? startDate, String? endDate, int? classId, int? teacherId, String? status}) async {}

  @override
  Future<List<dynamic>> getClassStudents(int classId, {String? search}) async => _mockClassStudents;

  @override
  Future<List<dynamic>> getUnassignedStudents({int? classId, String? search, bool onlyWithoutClass = false}) async =>
      _mockUnassignedStudents;

  @override
  Future<String?> assignStudentsToClass(int classId, List<int> studentIds, {String? academicYear}) async {
    lastAssignedClassId = classId;
    lastAssignedIds = List<int>.from(studentIds);
    return '${studentIds.length} étudiant(s) inscrit(s) avec succès.';
  }

  @override
  Future<String?> transferStudentClass(int studentId, int targetClassId, {String? academicYear}) async =>
      'Étudiant transféré avec succès.';

  @override
  Future<bool> removeStudentFromClass(int classId, int studentId) async => true;
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Gestion des classes, matières et emploi du temps - Tests Flutter', () {
    testWidgets('DirectorClassesScreen affiche les classes et permet la recherche', (tester) async {
      final mockProvider = MockPedagogyDirectorProvider(
        classes: [
          SchoolClassModel(id: 1, name: 'L3 Informatique', level: 'Licence 3', academicYear: '2024-2025', activeStudentsCount: 25),
          SchoolClassModel(id: 2, name: 'M1 Data Science', level: 'Master 1', academicYear: '2024-2025', activeStudentsCount: 18),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<DirectorProvider>.value(
            value: mockProvider,
            child: const DirectorClassesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('L3 Informatique'), findsOneWidget);
      expect(find.text('M1 Data Science'), findsOneWidget);
      expect(find.text('25 étudiant(s)'), findsOneWidget);
      expect(find.text('Voir les étudiants'), findsNWidgets(2));
      expect(find.text('Ajouter des étudiants'), findsNWidgets(2));

      // Recherche par mot-clé
      await tester.enterText(find.byType(TextField), 'Master');
      await tester.pumpAndSettle();
      expect(find.text('M1 Data Science'), findsOneWidget);
      expect(find.text('L3 Informatique'), findsNothing);
    });

    testWidgets('DirectorClassesScreen permet de consulter les étudiants et d\'affecter plusieurs étudiants', (tester) async {
      final mockProvider = MockPedagogyDirectorProvider(
        classes: [
          SchoolClassModel(id: 1, name: 'L1 Informatique', level: 'Licence 1', academicYear: '2025-2026', activeStudentsCount: 1),
          SchoolClassModel(id: 2, name: 'L2 Informatique', level: 'Licence 2', academicYear: '2025-2026', activeStudentsCount: 0),
        ],
        classStudents: [
          {'student_id': 1, 'name': 'Yasmine Idrissi', 'student_number': 'ETU2024001', 'email': 'yasmine@test.com'},
        ],
        unassignedStudents: [
          {'id': 11, 'name': 'Farah Ben Ali', 'student_number': 'ETU011', 'email': 'farah@test.com', 'current_class': null},
          {'id': 26, 'name': 'Malak Trabelsi', 'student_number': 'ETU026', 'email': 'malak@test.com', 'current_class': null},
        ],
      );

      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<DirectorProvider>.value(
            value: mockProvider,
            child: const DirectorClassesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Cliquer sur "Voir les étudiants" de L1 Informatique
      await tester.tap(find.text('Voir les étudiants').first);
      await tester.pumpAndSettle();

      expect(find.text('Yasmine Idrissi'), findsOneWidget);
      expect(find.byTooltip('Transférer vers une autre classe'), findsOneWidget);
      expect(find.byTooltip('Retirer de la classe'), findsOneWidget);

      // Fermer le dialogue
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();

      // 2. Cliquer sur "Ajouter des étudiants" de L1 Informatique
      await tester.tap(find.text('Ajouter des étudiants').first);
      await tester.pumpAndSettle();

      expect(find.text('Ajouter des étudiants à une classe'), findsOneWidget);
      expect(find.text('Farah Ben Ali'), findsOneWidget);
      expect(find.text('Malak Trabelsi'), findsOneWidget);

      // Sélectionner les deux étudiants
      await tester.tap(find.text('Farah Ben Ali'));
      await tester.tap(find.text('Malak Trabelsi'));
      await tester.pumpAndSettle();

      // Confirmer via "Affecter les étudiants (2)"
      await tester.tap(find.text('Affecter les étudiants (2)'));
      await tester.pumpAndSettle();

      expect(mockProvider.lastAssignedClassId, 1);
      expect(mockProvider.lastAssignedIds, [11, 26]);
    });

    testWidgets('DirectorSubjectsScreen affiche les matières, coefficients et recherche', (tester) async {
      final mockProvider = MockPedagogyDirectorProvider(
        subjects: [
          SubjectModel(id: 1, name: 'Architecture Logicielle', code: 'INFO301', coefficient: 3.0, assignmentsCount: 2),
          SubjectModel(id: 2, name: 'Bases de Données', code: 'BD202', coefficient: 4.0, assignmentsCount: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<DirectorProvider>.value(
            value: mockProvider,
            child: const DirectorSubjectsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Architecture Logicielle'), findsOneWidget);
      expect(find.text('INFO301'), findsOneWidget);
      expect(find.text('Coeff : 3.0'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'BD202');
      await tester.pumpAndSettle();
      expect(find.text('Bases de Données'), findsOneWidget);
      expect(find.text('Architecture Logicielle'), findsNothing);
    });

    testWidgets('DirectorSessionsScreen affiche le tableau hebdomadaire avec les jours et les séances', (tester) async {
      final now = DateTime.now();
      final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
      final mondayStr = '${monday.year.toString().padLeft(4, '0')}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';

      final mockProvider = MockPedagogyDirectorProvider(
        classes: [
          SchoolClassModel(id: 1, name: 'L3 Info', level: 'L3', academicYear: '2024-2025'),
        ],
        subjects: [
          SubjectModel(id: 1, name: 'Développement Mobile', code: 'MOB301', coefficient: 3.0),
        ],
        teachers: [
          {'id': 1, 'name': 'Prof. Jean Martin', 'specialty': 'Informatique'},
        ],
        sessions: [
          SessionModel(
            id: 10,
            date: mondayStr,
            startTime: '08:30',
            endTime: '10:30',
            room: 'Salle TP 2',
            status: 'PLANIFIEE',
            subject: SubjectModel(id: 1, name: 'Développement Mobile', code: 'MOB301', coefficient: 3.0),
            schoolClass: SchoolClassModel(id: 1, name: 'L3 Info', level: 'L3', academicYear: '2024-2025'),
            teacher: {'id': 1, 'name': 'Prof. Jean Martin'},
          ),
        ],
      );

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<DirectorProvider>.value(
            value: mockProvider,
            child: const DirectorSessionsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tableau Hebdomadaire'), findsOneWidget);
      expect(find.text('Toutes les Séances'), findsOneWidget);
      expect(find.text('Lundi'), findsOneWidget);
      expect(find.text('Samedi'), findsOneWidget);
      expect(find.text('Développement Mobile'), findsOneWidget);
      expect(find.text('Salle TP 2'), findsOneWidget);
      expect(find.text('Prof. Jean Martin'), findsOneWidget);
      expect(find.text('Planifier une séance'), findsOneWidget);
    });
  });
}
