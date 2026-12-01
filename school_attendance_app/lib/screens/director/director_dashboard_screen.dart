import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/director_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/loading_overlay.dart';

class DirectorDashboardScreen extends StatefulWidget {
  const DirectorDashboardScreen({super.key});

  @override
  State<DirectorDashboardScreen> createState() => _DirectorDashboardScreenState();
}

class _DirectorDashboardScreenState extends State<DirectorDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadDashboard();
    });
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final auth = context.watch<AuthProvider>();
    final data = provider.dashboardData;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
          IconButton(
            icon: const Icon(Icons.manage_accounts_outlined),
            tooltip: 'Pédagogie',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.directorSubjects),
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && data == null,
        child: RefreshIndicator(
          onRefresh: () => context.read<DirectorProvider>().loadDashboard(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(auth.user?.name ?? 'Directeur'),
                const SizedBox(height: 24),

                // KPIs
                const Text('Vue d\'ensemble', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.of(context).size.width >= 1100 ? 3 : 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    StatCard(
                      label: 'Étudiants',
                      value: '${data?.totalStudents ?? 0}',
                      icon: Icons.people_outline,
                      color: AppConstants.primaryColor,
                      onTap: () => context.read<DirectorProvider>().setNavIndex(1, subTab: 0),
                    ),
                    StatCard(
                      label: 'Enseignants',
                      value: '${data?.totalTeachers ?? 0}',
                      icon: Icons.school_outlined,
                      color: AppConstants.accentColor,
                      onTap: () => context.read<DirectorProvider>().setNavIndex(1, subTab: 1),
                    ),
                    StatCard(
                      label: 'Classes',
                      value: '${data?.totalClasses ?? 0}',
                      icon: Icons.class_outlined,
                      color: AppConstants.secondaryColor,
                      onTap: () => context.read<DirectorProvider>().setNavIndex(2, subTab: 0),
                    ),
                    StatCard(
                      label: 'Matières',
                      value: '${data?.totalSubjects ?? 0}',
                      icon: Icons.book_outlined,
                      color: AppConstants.statusLate,
                      onTap: () => context.read<DirectorProvider>().setNavIndex(2, subTab: 1),
                    ),
                    StatCard(
                      label: 'Séances',
                      value: '${data?.totalSessions ?? 0}',
                      icon: Icons.calendar_month_outlined,
                      color: AppConstants.sessionPlanned,
                      onTap: () => context.read<DirectorProvider>().setNavIndex(3),
                    ),
                    StatCard(
                      label: 'Réclamations',
                      value: '${data?.pendingComplaints ?? 0} en attente',
                      icon: Icons.message_outlined,
                      color: (data?.pendingComplaints ?? 0) > 0 ? AppConstants.statusAbsent : AppConstants.statusPresent,
                      onTap: () => context.read<DirectorProvider>().setNavIndex(4),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Assiduité globale
                const Text('Assiduité globale', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildAttendanceCard(data),
                const SizedBox(height: 20),

                // Graphique
                if (data != null && (data.presents + data.absences + data.lates) > 0) ...[
                  const Text('Répartition des présences', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildPieChart(data),
                  const SizedBox(height: 20),
                ],

                // Réclamations
                const Text('Réclamations', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'En attente',
                        value: '${data?.pendingComplaints ?? 0}',
                        icon: Icons.pending_outlined,
                        color: AppConstants.statusPending,
                        onTap: () => context.read<DirectorProvider>().setNavIndex(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Acceptées',
                        value: '${data?.acceptedComplaints ?? 0}',
                        icon: Icons.check_circle_outline,
                        color: AppConstants.statusPresent,
                        onTap: () => context.read<DirectorProvider>().setNavIndex(4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Stats par classe
                if (data != null && data.statsByClass.isNotEmpty) ...[
                  const Text('Assiduité par classe', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...data.statsByClass.map((s) => _ClassStatTile(stat: s as Map<String, dynamic>)),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String name) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppConstants.secondaryColor, Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppConstants.secondaryColor.withOpacity(0.3),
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
                const Text('Espace Directeur', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text('Administration générale', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.admin_panel_settings, color: Colors.white38, size: 56),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard(dynamic data) {
    final rate = data?.globalAttendanceRate ?? 0.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppConstants.primaryColor.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Taux global', style: TextStyle(fontWeight: FontWeight.w600)),
              Text(
                '${rate.toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppConstants.statusPresent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: rate / 100,
              backgroundColor: AppConstants.dividerColor,
              color: rate >= 80 ? AppConstants.statusPresent : AppConstants.statusAbsent,
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MiniStat(label: 'Présent', value: '${data?.presents ?? 0}', color: AppConstants.statusPresent),
              _MiniStat(label: 'Absent', value: '${data?.absences ?? 0}', color: AppConstants.statusAbsent),
              _MiniStat(label: 'Retard', value: '${data?.lates ?? 0}', color: AppConstants.statusLate),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPieChart(dynamic data) {
    final presents = (data?.presents ?? 0).toDouble();
    final absences = (data?.absences ?? 0).toDouble();
    final lates = (data?.lates ?? 0).toDouble();
    final total = presents + absences + lates;
    if (total == 0) return const SizedBox.shrink();

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppConstants.primaryColor.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: presents,
                    color: AppConstants.statusPresent,
                    title: '${(presents / total * 100).toStringAsFixed(0)}%',
                    radius: 70,
                    titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  PieChartSectionData(
                    value: absences,
                    color: AppConstants.statusAbsent,
                    title: '${(absences / total * 100).toStringAsFixed(0)}%',
                    radius: 70,
                    titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  PieChartSectionData(
                    value: lates,
                    color: AppConstants.statusLate,
                    title: '${(lates / total * 100).toStringAsFixed(0)}%',
                    radius: 70,
                    titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Legend(color: AppConstants.statusPresent, label: 'Présent'),
              const SizedBox(height: 8),
              _Legend(color: AppConstants.statusAbsent, label: 'Absent'),
              const SizedBox(height: 8),
              _Legend(color: AppConstants.statusLate, label: 'Retard'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary)),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _ClassStatTile extends StatelessWidget {
  final Map<String, dynamic> stat;

  const _ClassStatTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    final rate = double.tryParse(stat['attendance_rate']?.toString() ?? '0') ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: AppConstants.primaryColor.withOpacity(0.04), blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat['class_name']?.toString() ?? 'Classe',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${stat['total_students'] ?? 0} étudiants',
                  style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${rate.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: rate >= 80 ? AppConstants.statusPresent : AppConstants.statusAbsent,
                ),
              ),
              const Text('assiduité', style: TextStyle(fontSize: 10, color: AppConstants.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
