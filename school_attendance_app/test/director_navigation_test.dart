import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_attendance_app/providers/auth_provider.dart';
import 'package:school_attendance_app/providers/director_provider.dart';
import 'package:school_attendance_app/screens/director/director_shell.dart';
import 'package:school_attendance_app/screens/director/director_users_page.dart';
import 'package:school_attendance_app/screens/director/director_pedagogy_page.dart';

class FakeDirectorProvider extends DirectorProvider {
  @override
  Future<void> loadDashboard() async {}

  @override
  Future<void> loadStudents({String? search, int? classId, bool? isActive}) async {}

  @override
  Future<void> loadTeachers({String? search, bool? isActive}) async {}

  @override
  Future<void> loadClasses() async {}

  @override
  Future<void> loadSubjects() async {}

  @override
  Future<void> loadSessions({String? date, String? status, int? classId, int? teacherId}) async {}

  @override
  Future<void> loadTimetable({String? startDate, String? endDate, int? classId, int? teacherId, String? status}) async {}

  @override
  Future<void> loadAssignments({int? classId, int? teacherId, int? subjectId}) async {}

  @override
  Future<void> loadComplaints({String? status}) async {}

  @override
  Future<void> loadAuditLogs({String? action, String? entityType}) async {}
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Espace Direction - Tests de navigation et composants', () {
    test('DirectorProvider gère les onglets et sous-onglets correctement', () {
      final provider = DirectorProvider();

      expect(provider.selectedNavIndex, 0);
      expect(provider.usersSubTabIndex, 0);
      expect(provider.pedagogySubTabIndex, 0);

      // Changer vers Utilisateurs -> Enseignants
      provider.setNavIndex(1, subTab: 1);
      expect(provider.selectedNavIndex, 1);
      expect(provider.usersSubTabIndex, 1);

      // Changer vers Pédagogie -> Matières
      provider.setNavIndex(2, subTab: 1);
      expect(provider.selectedNavIndex, 2);
      expect(provider.pedagogySubTabIndex, 1);

      // Changer vers Séances
      provider.setNavIndex(3);
      expect(provider.selectedNavIndex, 3);

      // Changer vers Réclamations
      provider.setNavIndex(4);
      expect(provider.selectedNavIndex, 4);

      // Changer vers Audit
      provider.setNavIndex(5);
      expect(provider.selectedNavIndex, 5);
    });

    testWidgets('DirectorUsersPage affiche les deux sous-onglets Étudiants et Enseignants', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<DirectorProvider>(create: (_) => FakeDirectorProvider()),
            ],
            child: const DirectorUsersPage(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Étudiants'), findsWidgets);
      expect(find.text('Enseignants'), findsWidgets);
      expect(find.text('Gestion des Utilisateurs'), findsOneWidget);
    });

    testWidgets('DirectorPedagogyPage affiche les deux sous-onglets Classes et Matières', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<DirectorProvider>(create: (_) => FakeDirectorProvider()),
            ],
            child: const DirectorPedagogyPage(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Classes'), findsWidgets);
      expect(find.text('Matières'), findsWidgets);
      expect(find.text('Gestion Pédagogique'), findsOneWidget);
    });

    testWidgets('DirectorShell affiche la Sidebar Windows complète sur écran large', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider<DirectorProvider>(create: (_) => FakeDirectorProvider()),
            ],
            child: const DirectorShell(),
          ),
        ),
      );
      await tester.pump();

      // Vérifier la présence des éléments de la barre latérale Desktop
      expect(find.text('SchoolAttendance'), findsOneWidget);
      expect(find.text('Direction de l\'école'), findsOneWidget);
      expect(find.text('Tableau de bord'), findsWidgets);
      expect(find.text('Utilisateurs'), findsOneWidget);
      expect(find.text('Pédagogie'), findsOneWidget);
      expect(find.text('Séances & Emploi'), findsOneWidget);
      expect(find.text('Réclamations'), findsWidgets);
      expect(find.text('Journal d\'Audit'), findsOneWidget);
      expect(find.text('Déconnexion'), findsOneWidget);
    });
  });
}
