import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:school_attendance_app/models/session_model.dart';
import 'package:school_attendance_app/models/subject_model.dart';
import 'package:school_attendance_app/models/school_class_model.dart';
import 'package:school_attendance_app/providers/student_provider.dart';
import 'package:school_attendance_app/screens/student/student_timetable_screen.dart';
import 'package:school_attendance_app/screens/student/declare_absence_screen.dart';
import 'package:school_attendance_app/widgets/session_detail_sheet.dart';

class FakeStudentProvider extends StudentProvider {
  @override
  Future<void> loadTimetable({String? startDate, String? endDate, String? status}) async {
    // Simule une exécution synchrone/instantanée sans appel réseau Dio
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Emploi du temps interactif - Tests des composants', () {
    testWidgets('StudentTimetableScreen affiche la barre de navigation et les jours de la semaine', (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<StudentProvider>(create: (_) => FakeStudentProvider()),
          ],
          child: const MaterialApp(
            home: StudentTimetableScreen(),
          ),
        ),
      );

      // Vérification des éléments de navigation de la semaine
      expect(find.text('Emploi du temps'), findsOneWidget);
      expect(find.text('Aujourd\'hui'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);

      // Vérification des pastilles de jours (Lundi à Samedi)
      expect(find.text('LUN'), findsOneWidget);
      expect(find.text('MAR'), findsOneWidget);
      expect(find.text('MER'), findsOneWidget);
      expect(find.text('JEU'), findsOneWidget);
      expect(find.text('VEN'), findsOneWidget);
      expect(find.text('SAM'), findsOneWidget);

      // Vérification des filtres
      expect(find.text('Toute la semaine'), findsOneWidget);
      expect(find.text('Tous les statuts'), findsOneWidget);
    });

    testWidgets('SessionDetailSheet affiche correctement les détails et l\'action étudiant', (tester) async {
      final fakeSession = SessionModel(
        id: 42,
        date: '2026-11-25',
        startTime: '08:30:00',
        endTime: '10:30:00',
        room: 'Salle B204',
        status: 'PLANIFIEE',
        subject: SubjectModel(id: 1, name: 'Génie Logiciel', code: 'GL101', coefficient: 3),
        schoolClass: SchoolClassModel(id: 1, name: 'ING-1 INFO', level: 'L3', academicYear: '2024-2025'),
        teacher: {'name': 'Prof. Martin', 'specialty': 'Informatique'},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SessionDetailSheet(
              session: fakeSession,
              isStudent: true,
            ),
          ),
        ),
      );

      // Vérifications du contenu
      expect(find.text('Génie Logiciel'), findsOneWidget);
      expect(find.text('GL101'), findsOneWidget);
      expect(find.text('Salle B204'), findsOneWidget);
      expect(find.text('ING-1 INFO'), findsOneWidget);
      expect(find.text('Prof. Martin'), findsOneWidget);
      expect(find.text('Informatique'), findsOneWidget);

      // Bouton d'action étudiant présent pour séance planifiée
      expect(find.text('Déclarer une absence pour ce cours'), findsOneWidget);
    });

    testWidgets('SessionDetailSheet affiche les actions enseignant (Appel et Roster)', (tester) async {
      final fakeSession = SessionModel(
        id: 42,
        date: '2026-11-25',
        startTime: '10:45:00',
        endTime: '12:45:00',
        room: 'Labo C1',
        status: 'PLANIFIEE',
        subject: SubjectModel(id: 2, name: 'Bases de Données', code: 'BDD', coefficient: 2),
        schoolClass: SchoolClassModel(id: 1, name: 'ING-1 INFO', level: 'L3', academicYear: '2024-2025'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SessionDetailSheet(
              session: fakeSession,
              isTeacher: true,
            ),
          ),
        ),
      );

      // Actions enseignant
      expect(find.text('Feuille d\'appel'), findsOneWidget);
      expect(find.text('Faire l\'appel'), findsOneWidget);
    });

    testWidgets('DeclareAbsenceScreen pré-sélectionne la séance transmise en argument', (tester) async {
      final fakeSession = SessionModel(
        id: 77,
        date: '2026-11-26',
        startTime: '14:00:00',
        endTime: '16:00:00',
        room: 'Amphi A',
        status: 'PLANIFIEE',
        subject: SubjectModel(id: 3, name: 'Sécurité Informatique', code: 'SEC', coefficient: 3),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<StudentProvider>(create: (_) => FakeStudentProvider()),
          ],
          child: MaterialApp(
            home: const SizedBox(),
            routes: {
              '/declare': (ctx) => const DeclareAbsenceScreen(),
            },
          ),
        ),
      );

      final context = tester.element(find.byType(SizedBox));
      Navigator.of(context).pushNamed('/declare', arguments: fakeSession);
      await tester.pumpAndSettle();

      expect(find.text('Déclarer une absence'), findsOneWidget);
      expect(find.textContaining('Sécurité Informatique'), findsOneWidget);
    });
  });
}
