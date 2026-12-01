import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/teacher_provider.dart';
import '../../routes/app_routes.dart';
import 'teacher_dashboard_screen.dart';
import 'teacher_classes_screen.dart';
import 'teacher_sessions_screen.dart';
import 'absence_declarations_screen.dart';
import 'teacher_complaints_screen.dart';

class TeacherShell extends StatefulWidget {
  const TeacherShell({super.key});

  @override
  State<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends State<TeacherShell> {
  final List<Widget> _pages = const [
    TeacherDashboardScreen(),
    TeacherClassesScreen(embedded: true),
    TeacherSessionsScreen(),
    AbsenceDeclarationsScreen(),
    TeacherComplaintsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TeacherProvider>().loadDashboard();
      context.read<TeacherProvider>().loadCourses();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter de l\'Espace Enseignant ?'),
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
    final teacherProvider = context.watch<TeacherProvider>();
    final auth = context.watch<AuthProvider>();
    final currentIndex = teacherProvider.selectedNavIndex;
    final dashboardData = teacherProvider.dashboardData;
    final pendingDeclarations = dashboardData?.pendingAbsenceDeclarations ?? 0;
    final pendingComplaints = dashboardData?.pendingComplaints ?? 0;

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
                    color: Colors.black.withValues(alpha: 0.04),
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
                            color: AppConstants.accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.school, color: AppConstants.accentColor, size: 26),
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
                                'Espace Enseignant',
                                style: TextStyle(
                                  color: AppConstants.accentColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Carte profil Enseignant connecté
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConstants.accentColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppConstants.accentColor,
                          child: Text(
                            auth.user?.name.isNotEmpty == true ? auth.user!.name[0].toUpperCase() : 'E',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.user?.name ?? 'Enseignant',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const Text(
                                'Corps professoral',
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
                          onTap: () => teacherProvider.setNavIndex(0),
                        ),
                        _buildNavTile(
                          index: 1,
                          icon: Icons.school_outlined,
                          selectedIcon: Icons.school,
                          label: 'Mes Classes',
                          subtitle: 'Effectifs & Matières',
                          selected: currentIndex == 1,
                          onTap: () => teacherProvider.setNavIndex(1),
                        ),
                        _buildNavTile(
                          index: 2,
                          icon: Icons.calendar_month_outlined,
                          selectedIcon: Icons.calendar_month,
                          label: 'Séances & Appel',
                          subtitle: 'Emploi & Présences',
                          selected: currentIndex == 2,
                          onTap: () => teacherProvider.setNavIndex(2),
                        ),
                        _buildNavTile(
                          index: 3,
                          icon: Icons.notifications_outlined,
                          selectedIcon: Icons.notifications,
                          label: 'Déclarations',
                          badgeCount: pendingDeclarations,
                          selected: currentIndex == 3,
                          onTap: () => teacherProvider.setNavIndex(3),
                        ),
                        _buildNavTile(
                          index: 4,
                          icon: Icons.message_outlined,
                          selectedIcon: Icons.message,
                          label: 'Réclamations',
                          badgeCount: pendingComplaints,
                          selected: currentIndex == 4,
                          onTap: () => teacherProvider.setNavIndex(4),
                        ),
                      ],
                    ),
                  ),

                  // Pied de sidebar : Bouton déconnexion
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _logout,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Icon(Icons.logout, color: AppConstants.statusAbsent, size: 20),
                            const SizedBox(width: 12),
                            Text(
                              'Déconnexion',
                              style: TextStyle(
                                color: AppConstants.statusAbsent,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),

            // Contenu principal (chargement paresseux de l'onglet actif pour éviter la saturation réseau)
            Expanded(
              child: _pages[currentIndex],
            ),
          ],
        ),
      );
    }

    // Vue Mobile / Fenêtre compacte (< 800px)
    return Scaffold(
      body: _pages[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => teacherProvider.setNavIndex(index),
        backgroundColor: Colors.white,
        indicatorColor: AppConstants.accentColor.withValues(alpha: 0.12),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppConstants.accentColor),
            label: 'Accueil',
          ),
          const NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school, color: AppConstants.accentColor),
            label: 'Classes',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: AppConstants.accentColor),
            label: 'Séances',
          ),
          NavigationDestination(
            icon: pendingDeclarations > 0
                ? Badge(
                    label: Text('$pendingDeclarations'),
                    child: const Icon(Icons.notifications_outlined),
                  )
                : const Icon(Icons.notifications_outlined),
            selectedIcon: const Icon(Icons.notifications, color: AppConstants.accentColor),
            label: 'Déclarations',
          ),
          NavigationDestination(
            icon: pendingComplaints > 0
                ? Badge(
                    label: Text('$pendingComplaints'),
                    child: const Icon(Icons.message_outlined),
                  )
                : const Icon(Icons.message_outlined),
            selectedIcon: const Icon(Icons.message, color: AppConstants.accentColor),
            label: 'Réclamations',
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
    int badgeCount = 0,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: selected ? AppConstants.accentColor.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          leading: Icon(
            selected ? selectedIcon : icon,
            color: selected ? AppConstants.accentColor : AppConstants.textSecondary,
            size: 22,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? AppConstants.accentColor : AppConstants.textPrimary,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: selected ? AppConstants.accentColor.withValues(alpha: 0.8) : AppConstants.textSecondary,
                  ),
                )
              : null,
          trailing: badgeCount > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppConstants.statusAbsent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
