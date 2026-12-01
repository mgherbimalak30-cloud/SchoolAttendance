import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import 'director_students_screen.dart' show UserTile, FilterToggle;

class DirectorTeachersScreen extends StatefulWidget {
  final bool embedded;
  const DirectorTeachersScreen({super.key, this.embedded = false});

  @override
  State<DirectorTeachersScreen> createState() => _DirectorTeachersScreenState();
}

class _DirectorTeachersScreenState extends State<DirectorTeachersScreen> {
  final _searchCtrl = TextEditingController();
  bool? _filterActive;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadTeachers();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _search() {
    context.read<DirectorProvider>().loadTeachers(
      search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
      isActive: _filterActive,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final teachers = provider.teachers;

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Enseignants'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () async {
                    await Navigator.of(context).pushNamed(AppRoutes.directorTeacherForm);
                    if (context.mounted) context.read<DirectorProvider>().loadTeachers();
                  },
                ),
              ],
            ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && teachers.isEmpty,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Rechercher un enseignant...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onSubmitted: (_) => _search(),
                      onChanged: (v) { if (v.isEmpty) _search(); },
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
                      onPressed: () => Navigator.of(context).pushNamed(AppRoutes.directorTeacherForm),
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
                onRefresh: () => provider.loadTeachers(),
                child: teachers.isEmpty && !provider.isLoading
                    ? EmptyState(
                        message: 'Aucun enseignant trouvé',
                        icon: Icons.school_outlined,
                        onAction: () async {
                          await Navigator.of(context).pushNamed(AppRoutes.directorTeacherForm);
                          if (context.mounted) context.read<DirectorProvider>().loadTeachers();
                        },
                        actionLabel: 'Ajouter un enseignant',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: teachers.length,
                        itemBuilder: (ctx, i) {
                          final t = teachers[i] as Map<String, dynamic>;
                          final user = t['user'] as Map<String, dynamic>? ?? t;
                          final name = user['name'] ?? 'Enseignant';
                          final email = user['email'] ?? '';
                          final isActive = user['is_active'] == true || user['is_active'] == 1;
                          final teacherId = (t['id'] ?? user['id']) as int? ?? (int.tryParse(t['id']?.toString() ?? '') ?? 0);

                          return UserTile(
                            name: name,
                            subtitle: email,
                            isActive: isActive,
                            icon: Icons.school_outlined,
                            onEdit: () async {
                              await Navigator.of(context).pushNamed(
                                AppRoutes.directorTeacherForm,
                                arguments: {'teacher': t, 'editing': true},
                              );
                              if (context.mounted) context.read<DirectorProvider>().loadTeachers();
                            },
                            onToggle: () async {
                              await provider.toggleTeacherStatus(teacherId);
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
}
