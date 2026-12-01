import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/student_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/session_card.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadDashboard();
    });
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>();
    final auth = context.watch<AuthProvider>();
    final data = student.dashboardData;

    return Scaffold(
      backgroundColor: AppConstants.surfaceColor,
      appBar: AppBar(
        title: Text('Bonjour, ${auth.user?.name.split(' ').first ?? ''}'),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Se déconnecter',
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: student.isLoading && data == null,
        child: RefreshIndicator(
          onRefresh: () => context.read<StudentProvider>().loadDashboard(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header card
                _buildHeaderCard(data),
                const SizedBox(height: 24),

                // Stats KPI
                const Text(
                  'Mes statistiques',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.textPrimary,
                  ),
                ),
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
                      label: 'Taux d\'assiduité',
                      value: '${(data?.attendanceRate ?? 0).toStringAsFixed(1)}%',
                      icon: Icons.trending_up,
                      color: AppConstants.statusPresent,
                    ),
                    StatCard(
                      label: 'Présences',
                      value: '${data?.presents ?? 0}',
                      icon: Icons.check_circle_outline,
                      color: AppConstants.primaryColor,
                    ),
                    StatCard(
                      label: 'Absences',
                      value: '${data?.absences ?? 0}',
                      icon: Icons.cancel_outlined,
                      color: AppConstants.statusAbsent,
                    ),
                    StatCard(
                      label: 'Retards',
                      value: '${data?.lates ?? 0}',
                      icon: Icons.schedule_outlined,
                      color: AppConstants.statusLate,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Actions rapides
                const Text(
                  'Actions rapides',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionCard(
                        label: 'Déclarer une absence',
                        icon: Icons.edit_note_outlined,
                        color: AppConstants.statusPending,
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.studentDeclareAbsence),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionCard(
                        label: 'Faire une réclamation',
                        icon: Icons.send_outlined,
                        color: AppConstants.accentColor,
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.studentSubmitComplaint),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Prochaines séances
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Prochaines séances',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.textPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Voir tout'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (data == null || data.upcomingSessions.isEmpty)
                  const EmptyState(
                    message: 'Aucune séance prochaine',
                    icon: Icons.calendar_today_outlined,
                  )
                else
                  ...data.upcomingSessions.map((s) => SessionCard(session: s)),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(dynamic data) {
    final rate = data?.attendanceRate ?? 0.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppConstants.primaryColor, Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppConstants.primaryColor.withOpacity(0.3),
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
                const Text(
                  'Mon assiduité',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  '${rate.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${data?.presents ?? 0} présences sur ${data?.totalRecords ?? 0} séances',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  value: rate / 100,
                  backgroundColor: Colors.white24,
                  color: Colors.white,
                  strokeWidth: 6,
                ),
              ),
              Icon(
                rate >= 80 ? Icons.emoji_events : Icons.school,
                color: Colors.white,
                size: 28,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
