import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_attendance_app/models/attendance_report_model.dart';
import 'package:school_attendance_app/models/school_class_model.dart';
import 'package:school_attendance_app/providers/director_provider.dart';
import 'package:school_attendance_app/services/report_service.dart';
import 'package:school_attendance_app/widgets/attendance_report_dialog.dart';

class FakeReportService extends ReportService {
  @override
  Future<AttendanceReportData> getAttendanceReportPreview({
    required bool isTeacher,
    int? classId,
    String? month,
    String? startDate,
    String? endDate,
    int? sessionId,
  }) async {
    return AttendanceReportData(
      schoolName: 'School Attendance — Campus Universitaire',
      generatedAt: '2026-11-24T00:30:00.000000Z',
      generatedAtFormatted: '24/11/2026 à 00:30',
      generatedBy: 'Dr. Ahmed Benali (Directeur)',
      periodLabel: 'Mois de novembre 2026',
      classInfo: {
        'id': 1,
        'name': 'L3 Informatique',
        'level': 'L3',
        'academic_year': '2026-2027',
      },
      summary: AttendanceReportSummary(
        totalStudents: 25,
        totalSessions: 8,
        totalRecords: 200,
        totalPresents: 180,
        totalAbsences: 15,
        totalLates: 5,
        globalAttendanceRate: 90.0,
      ),
      students: [],
    );
  }
}

class FakeDirectorProvider extends DirectorProvider {
  @override
  List<SchoolClassModel> get classes => [
        SchoolClassModel(
          id: 1,
          name: 'L3 Informatique',
          level: 'L3',
          academicYear: '2026-2027',
          activeStudentsCount: 25,
        ),
      ];

  @override
  Future<void> loadClasses() async {}
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Module d\'exportation des rapports d\'assiduité - Tests Flutter', () {
    test('AttendanceReportData désérialise fidèlement les données JSON du backend', () {
      final json = {
        'school_name': 'School Attendance — Campus Universitaire',
        'generated_at': '2026-11-24T00:30:00.000000Z',
        'generated_at_formatted': '24/11/2026 à 00:30',
        'generated_by': 'Dr. Ahmed Benali (Directeur)',
        'period_label': 'Mois de novembre 2026',
        'class': {
          'id': 1,
          'name': 'L3 Informatique',
          'level': 'L3',
          'academic_year': '2026-2027',
        },
        'summary': {
          'total_students': 25,
          'total_sessions': 8,
          'total_records': 200,
          'total_presents': 180,
          'total_absences': 15,
          'total_lates': 5,
          'global_attendance_rate': 90.0,
        },
        'students': [
          {
            'student_id': 1,
            'student_number': 'ETU2026001',
            'name': 'Yasmine Idrissi',
            'email': 'yasmine@schoolattendance.test',
            'total_sessions': 8,
            'total_records': 8,
            'presents': 7,
            'absences': 1,
            'lates': 0,
            'attendance_rate': 87.5,
            'appreciation': 'Satisfaisant',
          },
        ],
      };

      final report = AttendanceReportData.fromJson(json);

      expect(report.schoolName, 'School Attendance — Campus Universitaire');
      expect(report.className, 'L3 Informatique');
      expect(report.periodLabel, 'Mois de novembre 2026');
      expect(report.summary.totalStudents, 25);
      expect(report.summary.totalSessions, 8);
      expect(report.summary.globalAttendanceRate, 90.0);
      expect(report.students.length, 1);
      expect(report.students.first.name, 'Yasmine Idrissi');
      expect(report.students.first.attendanceRate, 87.5);
      expect(report.students.first.appreciation, 'Satisfaisant');
    });

    testWidgets('AttendanceReportDialog affiche l\'interface d\'exportation et les options de format', (tester) async {
      final fakeDirectorProvider = FakeDirectorProvider();

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<DirectorProvider>.value(
            value: fakeDirectorProvider,
            child: Scaffold(
              body: AttendanceReportDialog(
                isTeacher: false,
                initialClassId: 1,
                initialClassName: 'L3 Informatique',
                reportService: FakeReportService(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Vérifier le titre et les sous-titres
      expect(find.text('Exporter le rapport d\'assiduité'), findsOneWidget);
      expect(find.text('Supervision globale de l\'établissement'), findsOneWidget);

      // Vérifier les choix de période
      expect(find.text('Année complète'), findsOneWidget);
      expect(find.text('Mois en cours'), findsOneWidget);
      expect(find.text('Période spécifique'), findsOneWidget);

      // Vérifier les boutons d'exportation
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('Excel (.xls)'), findsOneWidget);
      expect(find.text('CSV'), findsOneWidget);
    });
  });
}
