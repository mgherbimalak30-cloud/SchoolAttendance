import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:school_attendance_app/models/school_class_model.dart';
import 'package:school_attendance_app/models/subject_model.dart';
import 'package:school_attendance_app/models/teaching_assignment_model.dart';
import 'package:school_attendance_app/models/user_model.dart';
import 'package:school_attendance_app/providers/auth_provider.dart';
import 'package:school_attendance_app/providers/teacher_provider.dart';
import 'package:school_attendance_app/screens/teacher/teacher_classes_screen.dart';
import 'package:school_attendance_app/screens/teacher/teacher_shell.dart';

class FakeTeacherProvider extends TeacherProvider {
  List<TeachingAssignmentModel> _testCourses = [];

  void setTestCourses(List<TeachingAssignmentModel> courses) {
    _testCourses = courses;
    notifyListeners();
  }

  @override
  List<TeachingAssignmentModel> get courses => _testCourses;

  @override
  Future<void> loadDashboard() async {}

  @override
  Future<void> loadCourses() async {}

  @override
  Future<void> loadSessions({String? status, String? startDate, String? endDate}) async {}

  @override
  Future<void> loadAbsenceDeclarations({bool? teacherConfirmed}) async {}

  @override
  Future<void> loadComplaints({String? status}) async {}
}

class FakeAuthProvider extends AuthProvider {
  @override
  UserModel? get user => UserModel(
        id: 2,
        name: 'Prof. Dupont',
        email: 'prof.dupont@schoolattendance.test',
        role: 'enseignant',
        isActive: true,
      );
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('fr_FR', null);
  });

  group('Espace Enseignant - Tests écran Mes Classes', () {
    test('TeacherProvider regroupe correctement les affectations par classe', () {
      final provider = FakeTeacherProvider();

      final classL3 = SchoolClassModel(
        id: 1,
        name: 'L3 Informatique',
        level: 'L3',
        academicYear: '2026-2027',
        activeStudentsCount: 25,
      );

      final subjectAlgo = SubjectModel(
        id: 10,
        name: 'Algorithmique',
        code: 'ALGO1',
        coefficient: 3,
      );

      final subjectBDD = SubjectModel(
        id: 11,
        name: 'Bases de Données',
        code: 'BDD1',
        coefficient: 4,
      );

      final assignment1 = TeachingAssignmentModel(
        id: 101,
        academicYear: '2026-2027',
        schoolClass: classL3,
        subject: subjectAlgo,
        sessionsCount: 5,
      );

      final assignment2 = TeachingAssignmentModel(
        id: 102,
        academicYear: '2026-2027',
        schoolClass: classL3,
        subject: subjectBDD,
        sessionsCount: 3,
      );

      provider.setTestCourses([assignment1, assignment2]);

      final classes = provider.teacherClasses;
      expect(classes.length, 1);
      expect(classes.first.name, 'L3 Informatique');
      expect(classes.first.level, 'L3');
      expect(classes.first.studentsCount, 25);
      expect(classes.first.subjects.length, 2);
      expect(classes.first.totalSessionsCount, 8);
    });

    test('TeacherProvider gère une liste de cours vide (enseignant sans classe)', () {
      final provider = FakeTeacherProvider();
      provider.setTestCourses([]);

      final classes = provider.teacherClasses;
      expect(classes.isEmpty, true);
    });

    testWidgets('TeacherClassesScreen affiche l\'état vide quand aucune classe n\'est affectée', (tester) async {
      final provider = FakeTeacherProvider();
      provider.setTestCourses([]);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<TeacherProvider>.value(
            value: provider,
            child: const TeacherClassesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Aucune classe affectée'), findsOneWidget);
    });

    testWidgets('TeacherClassesScreen affiche les cartes de classes et filtre par recherche', (tester) async {
      final provider = FakeTeacherProvider();

      final class1 = SchoolClassModel(
        id: 1,
        name: 'L3 Informatique',
        level: 'L3',
        academicYear: '2026-2027',
        activeStudentsCount: 30,
      );
      final class2 = SchoolClassModel(
        id: 2,
        name: 'M1 Génie Logiciel',
        level: 'M1',
        academicYear: '2026-2027',
        activeStudentsCount: 20,
      );

      provider.setTestCourses([
        TeachingAssignmentModel(
          id: 1,
          academicYear: '2026-2027',
          schoolClass: class1,
          subject: SubjectModel(id: 1, name: 'Algorithmique', code: 'ALGO1', coefficient: 3),
        ),
        TeachingAssignmentModel(
          id: 2,
          academicYear: '2026-2027',
          schoolClass: class2,
          subject: SubjectModel(id: 2, name: 'Architecture Logicielle', code: 'ARCH1', coefficient: 4),
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<TeacherProvider>.value(
            value: provider,
            child: const TeacherClassesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Vérifier la présence des 2 classes
      expect(find.text('L3 Informatique'), findsOneWidget);
      expect(find.text('M1 Génie Logiciel'), findsOneWidget);
      expect(find.text('30 étud.'), findsOneWidget);
      expect(find.text('20 étud.'), findsOneWidget);

      // Effectuer une recherche
      await tester.enterText(find.byType(TextField), 'Génie');
      await tester.pumpAndSettle();

      expect(find.text('L3 Informatique'), findsNothing);
      expect(find.text('M1 Génie Logiciel'), findsOneWidget);
    });

    testWidgets('TeacherShell intègre Mes Classes dans la Sidebar Windows Desktop', (tester) async {
      final teacherProvider = FakeTeacherProvider();
      final authProvider = FakeAuthProvider();

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<TeacherProvider>.value(value: teacherProvider),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ],
          child: const MaterialApp(
            home: TeacherShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Vérifier les rubriques de la Sidebar Desktop
      expect(find.text('Tableau de bord'), findsOneWidget);
      expect(find.text('Mes Classes'), findsOneWidget);
      expect(find.text('Séances & Appel'), findsOneWidget);
      expect(find.text('Déclarations'), findsOneWidget);
      expect(find.text('Réclamations'), findsOneWidget);
      expect(find.text('Déconnexion'), findsOneWidget);

      // Cliquer sur Mes Classes
      await tester.tap(find.text('Mes Classes'));
      await tester.pumpAndSettle();

      expect(teacherProvider.selectedNavIndex, 1);
    });
  });
}
