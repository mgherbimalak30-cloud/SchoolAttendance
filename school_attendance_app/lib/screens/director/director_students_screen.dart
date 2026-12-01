import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class DirectorStudentsScreen extends StatefulWidget {
  final bool embedded;
  const DirectorStudentsScreen({super.key, this.embedded = false});

  @override
  State<DirectorStudentsScreen> createState() => _DirectorStudentsScreenState();
}

class _DirectorStudentsScreenState extends State<DirectorStudentsScreen> {
  final _searchCtrl = TextEditingController();
  bool? _filterActive;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadStudents();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _search() {
    context.read<DirectorProvider>().loadStudents(
      search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
      isActive: _filterActive,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final students = provider.students;

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Étudiants'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () async {
                    await Navigator.of(context).pushNamed(AppRoutes.directorStudentForm);
                    if (context.mounted) _search();
                  },
                ),
              ],
            ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && students.isEmpty,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Rechercher un étudiant...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _search();
                                },
                              )
                            : null,
                      ),
                      onSubmitted: (_) => _search(),
                      onChanged: (v) {
                        if (v.isEmpty) _search();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilterToggle(
                    value: _filterActive,
                    onChanged: (val) {
                      setState(() => _filterActive = val);
                      _search();
                    },
                  ),
                  if (widget.embedded) ...[
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).pushNamed(AppRoutes.directorStudentForm);
                        if (context.mounted) _search();
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Ajouter'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.secondaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadStudents(
                  search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
                  isActive: _filterActive,
                ),
                child: students.isEmpty && !provider.isLoading
                    ? EmptyState(
                        message: 'Aucun étudiant trouvé',
                        icon: Icons.people_outline,
                        onAction: () async {
                          await Navigator.of(context).pushNamed(AppRoutes.directorStudentForm);
                          if (context.mounted) _search();
                        },
                        actionLabel: 'Ajouter un étudiant',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: students.length,
                        itemBuilder: (ctx, i) {
                          final s = students[i] as Map<String, dynamic>;
                          final user = s['user'] as Map<String, dynamic>? ?? s;
                          final name = user['name'] ?? 'Étudiant';
                          final email = user['email'] ?? '';
                          final matricule = s['student_number'] ?? '';
                          final currentClass = s['current_class'] as Map<String, dynamic>?;
                          final className = currentClass?['name'] ?? 'Aucune classe';
                          final isActive = user['is_active'] == true || user['is_active'] == 1;
                          final studentId = (s['id'] ?? user['id']) as int? ?? (int.tryParse(s['id']?.toString() ?? '') ?? 0);

                          return UserTile(
                            name: name,
                            subtitle: '${matricule.isNotEmpty ? '$matricule • ' : ''}$email • Classe : $className',
                            isActive: isActive,
                            icon: Icons.person_outline,
                            onEdit: () async {
                              await Navigator.of(context).pushNamed(
                                AppRoutes.directorStudentForm,
                                arguments: {'student': s, 'editing': true},
                              );
                              if (context.mounted) _search();
                            },
                            onToggle: () async {
                              final confirmed = await _confirmToggle(context, name, isActive);
                              if (confirmed == true && mounted) {
                                await provider.toggleStudentStatus(studentId);
                              }
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmToggle(BuildContext context, String name, bool currentlyActive) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(currentlyActive ? 'Désactiver $name ?' : 'Activer $name ?'),
        content: Text(
          currentlyActive
              ? 'L\'étudiant ne pourra plus se connecter.'
              : 'L\'étudiant pourra à nouveau se connecter.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: currentlyActive ? AppConstants.statusAbsent : AppConstants.statusPresent),
            child: Text(currentlyActive ? 'Désactiver' : 'Activer', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class FilterToggle extends StatelessWidget {
  final bool? value;
  final ValueChanged<bool?> onChanged;

  const FilterToggle({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<bool?>(
      icon: const Icon(Icons.filter_list),
      itemBuilder: (ctx) => [
        const PopupMenuItem(value: null, child: Text('Tous')),
        const PopupMenuItem(value: true, child: Text('Actifs')),
        const PopupMenuItem(value: false, child: Text('Inactifs')),
      ],
      onSelected: onChanged,
    );
  }
}

class UserTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final bool isActive;
  final IconData icon;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  const UserTile({
    super.key,
    required this.name,
    required this.subtitle,
    required this.isActive,
    required this.icon,
    required this.onEdit,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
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
          CircleAvatar(
            radius: 22,
            backgroundColor: (isActive ? AppConstants.primaryColor : AppConstants.textSecondary).withOpacity(0.1),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                color: isActive ? AppConstants.primaryColor : AppConstants.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary)),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: (isActive ? AppConstants.statusPresent : AppConstants.textSecondary).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isActive ? 'Actif' : 'Inactif',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isActive ? AppConstants.statusPresent : AppConstants.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: onEdit, color: AppConstants.primaryColor),
          IconButton(
            icon: Icon(isActive ? Icons.block_outlined : Icons.check_circle_outline, size: 20),
            onPressed: onToggle,
            color: isActive ? AppConstants.statusAbsent : AppConstants.statusPresent,
          ),
        ],
      ),
    );
  }
}
