import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/director_provider.dart';
import '../../routes/app_routes.dart';
import 'director_dashboard_screen.dart';
import 'director_users_page.dart';
import 'director_pedagogy_page.dart';
import 'director_sessions_screen.dart';
import 'director_complaints_screen.dart';
import 'director_audit_logs_screen.dart';

class DirectorShell extends StatefulWidget {
  const DirectorShell({super.key});

  @override
  State<DirectorShell> createState() => _DirectorShellState();
}

class _DirectorShellState extends State<DirectorShell> {
  final List<Widget> _pages = const [
    DirectorDashboardScreen(),
    DirectorUsersPage(),
    DirectorPedagogyPage(),
    DirectorSessionsScreen(),
    DirectorComplaintsScreen(),
    DirectorAuditLogsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadDashboard();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter de l\'Espace Direction ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.statusAbsent),
            child: const Text('Se déconnecter', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final directorProvider = context.watch<DirectorProvider>();
    final auth = context.watch<AuthProvider>();
    final currentIndex = directorProvider.selectedNavIndex;
    final pendingComplaints = directorProvider.dashboardData?.pendingComplaints ?? 0;

    final isDesktop = MediaQuery.of(context).size.width >= 800;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            // Sidebar latérale Windows Desktop
            Container(
              width: 260,
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(2, 0),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Logo & Header établissement
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppConstants.secondaryColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.school, color: AppConstants.secondaryColor, size: 26),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SchoolAttendance',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Direction de l\'école',
                                style: TextStyle(color: AppConstants.secondaryColor, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Carte profil Directeur connecté
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConstants.secondaryColor.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppConstants.secondaryColor,
                          child: Text(
                            auth.user?.name.isNotEmpty == true ? auth.user!.name[0].toUpperCase() : 'D',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.user?.name ?? 'Directeur',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const Text(
                                'Administrateur',
                                style: TextStyle(color: AppConstants.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 16),

                  // Éléments du menu de navigation
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      children: [
                        _buildNavTile(
                          index: 0,
                          icon: Icons.dashboard_outlined,
                          selectedIcon: Icons.dashboard,
                          label: 'Tableau de bord',
                          selected: currentIndex == 0,
                          onTap: () => directorProvider.setNavIndex(0),
                        ),
                        _buildNavTile(
                          index: 1,
                          icon: Icons.people_outline,
                          selectedIcon: Icons.people,
                          label: 'Utilisateurs',
                          subtitle: 'Étudiants & Enseignants',
                          selected: currentIndex == 1,
                          onTap: () => directorProvider.setNavIndex(1),
                        ),
                        _buildNavTile(
                          index: 2,
                          icon: Icons.account_balance_outlined,
                          selectedIcon: Icons.account_balance,
                          label: 'Pédagogie',
                          subtitle: 'Classes & Matières',
                          selected: currentIndex == 2,
                          onTap: () => directorProvider.setNavIndex(2),
                        ),
                        _buildNavTile(
                          index: 3,
                          icon: Icons.calendar_month_outlined,
                          selectedIcon: Icons.calendar_month,
                          label: 'Séances & Emploi',
                          subtitle: 'Supervision globale',
                          selected: currentIndex == 3,
                          onTap: () => directorProvider.setNavIndex(3),
                        ),
                        _buildNavTile(
                          index: 4,
                          icon: Icons.message_outlined,
                          selectedIcon: Icons.message,
                          label: 'Réclamations',
                          badgeCount: pendingComplaints,
                          selected: currentIndex == 4,
                          onTap: () => directorProvider.setNavIndex(4),
                        ),
                        _buildNavTile(
                          index: 5,
                          icon: Icons.history_outlined,
                          selectedIcon: Icons.history,
                          label: 'Journal d\'Audit',
                          subtitle: 'Traçabilité légale',
                          selected: currentIndex == 5,
                          onTap: () => directorProvider.setNavIndex(5),
                        ),
                      ],
                    ),
                  ),

                  // Bas de page : Déconnexion
                  Container(
                    padding: const EdgeInsets.all(12),
                    child: Material(
                      color: Colors.transparent,
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        leading: const Icon(Icons.logout_outlined, color: AppConstants.statusAbsent, size: 20),
                        title: const Text('Déconnexion', style: TextStyle(color: AppConstants.statusAbsent, fontWeight: FontWeight.w600, fontSize: 13)),
                        onTap: _logout,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Contenu principal (chargement paresseux de l'onglet actif)
            Expanded(
              child: _pages[currentIndex],
            ),
          ],
        ),
      );
    }

    // Vue mobile / écran compact (< 800px)
    return Scaffold(
      body: _pages[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => directorProvider.setNavIndex(index),
        backgroundColor: Colors.white,
        indicatorColor: AppConstants.secondaryColor.withOpacity(0.12),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppConstants.secondaryColor),
            label: 'Accueil',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: AppConstants.secondaryColor),
            label: 'Utilisateurs',
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance, color: AppConstants.secondaryColor),
            label: 'Pédagogie',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: AppConstants.secondaryColor),
            label: 'Séances',
          ),
          NavigationDestination(
            icon: pendingComplaints > 0
                ? Badge.count(
                    count: pendingComplaints,
                    backgroundColor: AppConstants.statusAbsent,
                    child: const Icon(Icons.message_outlined),
                  )
                : const Icon(Icons.message_outlined),
            selectedIcon: const Icon(Icons.message, color: AppConstants.secondaryColor),
            label: 'Litiges',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history, color: AppConstants.secondaryColor),
            label: 'Audit',
          ),
        ],
      ),
    );
  }

  Widget _buildNavTile({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    String? subtitle,
    int? badgeCount,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: selected ? AppConstants.secondaryColor.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          dense: true,
          leading: Icon(
            selected ? selectedIcon : icon,
            color: selected ? AppConstants.secondaryColor : AppConstants.textSecondary,
            size: 22,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: selected ? AppConstants.secondaryColor : AppConstants.textPrimary,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              fontSize: 13,
            ),
          ),
          subtitle: subtitle != null
              ? Text(subtitle, style: TextStyle(fontSize: 10, color: selected ? AppConstants.secondaryColor.withOpacity(0.7) : AppConstants.textSecondary))
              : null,
          trailing: badgeCount != null && badgeCount > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppConstants.statusAbsent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeCount.toString(),
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
