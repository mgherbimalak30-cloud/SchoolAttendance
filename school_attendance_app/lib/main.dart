import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'utils/app_theme.dart';
import 'utils/constants.dart';
import 'services/api_service.dart';
import 'providers/auth_provider.dart';
import 'providers/student_provider.dart';
import 'providers/teacher_provider.dart';
import 'providers/director_provider.dart';
import 'routes/app_routes.dart';

// Auth
import 'screens/auth/login_screen.dart';

// Student
import 'screens/student/student_shell.dart';
import 'screens/student/student_timetable_screen.dart';
import 'screens/student/student_attendances_screen.dart';
import 'screens/student/declare_absence_screen.dart';
import 'screens/student/student_complaints_screen.dart';
import 'screens/student/submit_complaint_screen.dart';
import 'screens/student/student_complaint_detail_screen.dart';

// Teacher
import 'screens/teacher/teacher_shell.dart';
import 'screens/teacher/teacher_classes_screen.dart';
import 'screens/teacher/teacher_sessions_screen.dart' show TeacherSessionsScreen;
import 'screens/teacher/session_roster_screen.dart';
import 'screens/teacher/attendance_taking_screen.dart';
import 'screens/teacher/absence_declarations_screen.dart';
import 'screens/teacher/teacher_complaints_screen.dart';
import 'screens/teacher/teacher_complaint_detail_screen.dart';

// Director
import 'screens/director/director_shell.dart';
import 'screens/director/director_students_screen.dart';
import 'screens/director/student_form_screen.dart';
import 'screens/director/director_teachers_screen.dart';
import 'screens/director/teacher_form_screen.dart';
import 'screens/director/director_subjects_screen.dart';
import 'screens/director/director_classes_screen.dart';
import 'screens/director/director_sessions_screen.dart';
import 'screens/director/director_complaints_screen.dart';
import 'screens/director/director_complaint_decision_screen.dart';
import 'screens/director/director_audit_logs_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  await ApiService().initBaseUrl();
  runApp(const SchoolAttendanceApp());
}

class SchoolAttendanceApp extends StatelessWidget {
  const SchoolAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => StudentProvider()),
        ChangeNotifierProvider(create: (_) => TeacherProvider()),
        ChangeNotifierProvider(create: (_) => DirectorProvider()),
      ],
      child: MaterialApp(
        title: 'SchoolAttendance',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: '/',
        routes: {
          '/': (ctx) => const SplashRouter(),
          AppRoutes.login: (ctx) => const LoginScreen(),

          // Student
          AppRoutes.studentDashboard: (ctx) => const StudentShell(),
          AppRoutes.studentTimetable: (ctx) => const StudentTimetableScreen(),
          AppRoutes.studentAttendances: (ctx) => const StudentAttendancesScreen(),
          AppRoutes.studentDeclareAbsence: (ctx) => const DeclareAbsenceScreen(),
          AppRoutes.studentComplaints: (ctx) => const StudentComplaintsScreen(),
          AppRoutes.studentSubmitComplaint: (ctx) => const SubmitComplaintScreen(),
          AppRoutes.studentComplaintDetail: (ctx) => const StudentComplaintDetailScreen(),

          // Teacher
          AppRoutes.teacherDashboard: (ctx) => const TeacherShell(),
          AppRoutes.teacherClasses: (ctx) => const TeacherClassesScreen(),
          AppRoutes.teacherSessions: (ctx) => const TeacherSessionsScreen(),
          AppRoutes.teacherRoster: (ctx) => const SessionRosterScreen(),
          AppRoutes.teacherAttendanceTaking: (ctx) => const AttendanceTakingScreen(),
          AppRoutes.teacherDeclarations: (ctx) => const AbsenceDeclarationsScreen(),
          AppRoutes.teacherComplaints: (ctx) => const TeacherComplaintsScreen(),
          AppRoutes.teacherComplaintDetail: (ctx) => const TeacherComplaintDetailScreen(),

          // Director
          AppRoutes.directorDashboard: (ctx) => const DirectorShell(),
          AppRoutes.directorStudents: (ctx) => const DirectorStudentsScreen(),
          AppRoutes.directorStudentForm: (ctx) => const StudentFormScreen(),
          AppRoutes.directorTeachers: (ctx) => const DirectorTeachersScreen(),
          AppRoutes.directorTeacherForm: (ctx) => const TeacherFormScreen(),
          AppRoutes.directorSubjects: (ctx) => const DirectorSubjectsScreen(),
          AppRoutes.directorClasses: (ctx) => const DirectorClassesScreen(),
          AppRoutes.directorSessions: (ctx) => const DirectorSessionsScreen(),
          AppRoutes.directorComplaints: (ctx) => const DirectorComplaintsScreen(),
          AppRoutes.directorComplaintDecision: (ctx) => const DirectorComplaintDecisionScreen(),
          AppRoutes.directorAuditLogs: (ctx) => const DirectorAuditLogsScreen(),
        },
      ),
    );
  }
}

/// Écran de démarrage : vérifie l'authentification et redirige
class SplashRouter extends StatefulWidget {
  const SplashRouter({super.key});

  @override
  State<SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<SplashRouter> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkAuth();
      }
    });
  }

  Future<void> _checkAuth() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.checkAuth();

    if (!mounted) return;

    if (!authProvider.isAuthenticated) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    } else if (authProvider.isStudent) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.studentDashboard);
    } else if (authProvider.isTeacher) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.teacherDashboard);
    } else if (authProvider.isDirector) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.directorDashboard);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.school, color: AppConstants.primaryColor, size: 48),
            ),
            const SizedBox(height: 24),
            const Text(
              'SchoolAttendance',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Gestion des présences',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}
