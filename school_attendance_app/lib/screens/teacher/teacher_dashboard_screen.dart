import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/teacher_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/session_card.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TeacherProvider>().loadDashboard();
    });
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final auth = context.watch<AuthProvider>();
    final data = provider.dashboardData;

    return Scaffold(
      appBar: AppBar(
        title: Text('Bonjour, ${auth.user?.name.split(' ').first ?? 'Enseignant'}'),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && data == null,
        child: RefreshIndicator(
          onRefresh: () => context.read<TeacherProvider>().loadDashboard(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeaderCard(data),
                const SizedBox(height: 24),

                // Stats
                const Text('Statistiques', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    StatCard(
                      label: 'Étudiants',
                      value: '${data?.totalStudents ?? 0}',
                      icon: Icons.people_outline,
                      color: AppConstants.primaryColor,
                      onTap: () => context.read<TeacherProvider>().setNavIndex(1),
                    ),
                    StatCard(
                      label: 'Présences',
                      value: '${data?.totalPresents ?? 0}',
                      icon: Icons.check_circle_outline,
                      color: AppConstants.statusPresent,
                      onTap: () => context.read<TeacherProvider>().setNavIndex(2),
                    ),
                    StatCard(
                      label: 'Absences',
                      value: '${data?.totalAbsences ?? 0}',
                      icon: Icons.cancel_outlined,
                      color: AppConstants.statusAbsent,
                      onTap: () => context.read<TeacherProvider>().setNavIndex(2),
                    ),
                    StatCard(
                      label: 'Décl. en attente',
                      value: '${data?.pendingAbsenceDeclarations ?? 0}',
                      icon: Icons.notifications_outlined,
                      color: AppConstants.statusPending,
                      onTap: () => context.read<TeacherProvider>().setNavIndex(3),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Séances du jour
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Séances du jour (${data?.todaySessionsCount ?? 0})',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () => context.read<TeacherProvider>().setNavIndex(2),
                      child: const Text('Voir tout'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (data == null || data.todaySessions.isEmpty)
                  const EmptyState(
                    message: 'Aucune séance aujourd\'hui',
                    icon: Icons.today_outlined,
                  )
                else
                  ...data.todaySessions.map((s) => SessionCard(
                    session: s,
                    onTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.teacherRoster,
                      arguments: s,
                    ),
                  )),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(dynamic data) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppConstants.accentColor, Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppConstants.accentColor.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Séances aujourd\'hui', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                Text(
                  '${data?.todaySessionsCount ?? 0}',
                  style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${data?.pendingComplaints ?? 0} réclamation(s) en attente',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.school_outlined, color: Colors.white38, size: 64),
        ],
      ),
    );
  }
}
