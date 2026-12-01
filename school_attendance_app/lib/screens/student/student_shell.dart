import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import 'student_dashboard_screen.dart';
import 'student_timetable_screen.dart';
import 'student_attendances_screen.dart';
import 'student_complaints_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    StudentDashboardScreen(),
    StudentTimetableScreen(),
    StudentAttendancesScreen(),
    StudentComplaintsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: AppConstants.primaryColor.withOpacity(0.12),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppConstants.primaryColor),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today, color: AppConstants.primaryColor),
            label: 'Emploi du temps',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle, color: AppConstants.primaryColor),
            label: 'Présences',
          ),
          NavigationDestination(
            icon: Icon(Icons.message_outlined),
            selectedIcon: Icon(Icons.message, color: AppConstants.primaryColor),
            label: 'Réclamations',
          ),
        ],
      ),
    );
  }
}
