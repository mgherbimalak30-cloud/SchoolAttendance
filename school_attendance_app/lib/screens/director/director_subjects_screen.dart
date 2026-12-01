import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../models/subject_model.dart';

class DirectorSubjectsScreen extends StatefulWidget {
  final bool embedded;
  const DirectorSubjectsScreen({super.key, this.embedded = false});

  @override
  State<DirectorSubjectsScreen> createState() => _DirectorSubjectsScreenState();
}

class _DirectorSubjectsScreenState extends State<DirectorSubjectsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadSubjects();
      context.read<DirectorProvider>().loadClasses();
      context.read<DirectorProvider>().loadTeachers();
      context.read<DirectorProvider>().loadAssignments();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSubjectDialog({SubjectModel? subject}) {
    final nameCtrl = TextEditingController(text: subject?.name ?? '');
    final codeCtrl = TextEditingController(text: subject?.code ?? '');
    final coeffCtrl = TextEditingController(text: subject != null ? subject.coefficient.toString() : '3.0');
    final descCtrl = TextEditingController(text: subject?.description ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(subject == null ? 'Nouvelle matière' : 'Modifier la matière'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Intitulé de la matière *', prefixIcon: Icon(Icons.book_outlined)),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Intitulé obligatoire' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(labelText: 'Code (ex: INFO301) *', prefixIcon: Icon(Icons.code_outlined)),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Code obligatoire' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: coeffCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Coefficient (ex: 3.0) *', prefixIcon: Icon(Icons.numbers_outlined)),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Coefficient obligatoire';
                      final n = double.tryParse(v.trim());
                      if (n == null || n < 0.5 || n > 20) return 'Entre 0.5 et 20';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description (optionnelle)', prefixIcon: Icon(Icons.description_outlined)),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSubmitting = true);

                      final data = {
                        'name': nameCtrl.text.trim(),
                        'code': codeCtrl.text.trim().toUpperCase(),
                        'coefficient': double.tryParse(coeffCtrl.text.trim()) ?? 3.0,
                        'description': descCtrl.text.trim(),
                      };
                      final provider = context.read<DirectorProvider>();
                      bool success;
                      if (subject == null) {
                        success = await provider.createSubject(data);
                      } else {
                        success = await provider.updateSubject(subject.id, data);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? (subject == null ? 'Matière créée avec succès' : 'Matière mise à jour')
                                : (provider.errorMessage ?? 'Erreur'),
                          ),
                          backgroundColor: success ? AppConstants.statusPresent : AppConstants.statusAbsent,
                        ),
                      );
                      provider.loadSubjects();
                    },
              child: isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAssignSubjectDialog(SubjectModel subject) async {
    final provider = context.read<DirectorProvider>();
    await Future.wait([
      provider.loadClasses(),
      provider.loadTeachers(),
    ]);
    if (!mounted) return;

    final classes = provider.classes;
    final teachers = provider.teachers;

    if (classes.isEmpty || teachers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez d\'abord créer au moins une classe et un enseignant.'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
      return;
    }

    int? selectedClassId = classes.first.id;
    int? selectedTeacherId = teachers.first['id'] as int?;
    final yearCtrl = TextEditingController(text: '2024-2025');
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setAssignState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Affecter "${subject.name}"'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedClassId,
                decoration: const InputDecoration(labelText: 'Classe *', prefixIcon: Icon(Icons.class_outlined)),
                items: classes
                    .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.level})')))
                    .toList(),
                onChanged: (v) => setAssignState(() => selectedClassId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: selectedTeacherId,
                decoration: const InputDecoration(labelText: 'Enseignant responsable *', prefixIcon: Icon(Icons.person_outline)),
                items: teachers.map((t) {
                  final name = t['name'] ?? 'Enseignant #${t['id']}';
                  final spec = t['specialty'] != null ? ' - ${t['specialty']}' : '';
                  return DropdownMenuItem<int>(
                    value: t['id'] as int,
                    child: Text('$name$spec', overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) => setAssignState(() => selectedTeacherId = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: yearCtrl,
                decoration: const InputDecoration(labelText: 'Année académique *', prefixIcon: Icon(Icons.calendar_today_outlined)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: (isSaving || selectedClassId == null || selectedTeacherId == null)
                  ? null
                  : () async {
                      setAssignState(() => isSaving = true);
                      final ok = await provider.createAssignment({
                        'subject_id': subject.id,
                        'class_id': selectedClassId,
                        'teacher_id': selectedTeacherId,
                        'academic_year': yearCtrl.text.trim(),
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Affectation enregistrée avec succès !'
                                : (provider.errorMessage ?? 'Erreur lors de l\'affectation'),
                          ),
                          backgroundColor: ok ? AppConstants.statusPresent : AppConstants.statusAbsent,
                        ),
                      );
                      provider.loadSubjects();
                      provider.loadAssignments();
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Affecter'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final allSubjects = provider.subjects;
    final filteredSubjects = _searchQuery.isEmpty
        ? allSubjects
        : allSubjects.where((s) {
            final q = _searchQuery.toLowerCase();
            return s.name.toLowerCase().contains(q) || s.code.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Matières'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _showSubjectDialog(),
                ),
              ],
            ),
      floatingActionButton: widget.embedded
          ? FloatingActionButton.extended(
              heroTag: 'fab_director_subjects',
              onPressed: () => _showSubjectDialog(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Nouvelle matière', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: AppConstants.secondaryColor,
            )
          : null,
      body: LoadingOverlay(
        isLoading: provider.isLoading && allSubjects.isEmpty,
        child: Column(
          children: [
            // Barre de recherche
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              color: Colors.white,
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher une matière par intitulé, code...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  filled: true,
                  fillColor: AppConstants.surfaceColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadSubjects(),
                child: filteredSubjects.isEmpty && !provider.isLoading
                    ? EmptyState(
                        message: _searchQuery.isEmpty ? 'Aucune matière' : 'Aucune matière ne correspond à la recherche',
                        icon: Icons.book_outlined,
                        onAction: _searchQuery.isEmpty ? () => _showSubjectDialog() : null,
                        actionLabel: _searchQuery.isEmpty ? 'Ajouter une matière' : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredSubjects.length,
                        itemBuilder: (ctx, i) {
                          final sub = filteredSubjects[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppConstants.cardColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppConstants.dividerColor.withOpacity(0.5)),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppConstants.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.book_outlined, color: AppConstants.primaryColor, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(sub.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.blueGrey.shade50,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              sub.code,
                                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade800),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppConstants.secondaryColor.withOpacity(0.08),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Coeff : ${sub.coefficient}',
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppConstants.secondaryColor),
                                            ),
                                          ),
                                          if (sub.assignmentsCount != null)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: (sub.assignmentsCount ?? 0) > 0 ? const Color(0xFFE8F5E9) : Colors.grey.shade100,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                '${sub.assignmentsCount ?? 0} affectation(s)',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: (sub.assignmentsCount ?? 0) > 0 ? const Color(0xFF2E7D32) : AppConstants.textSecondary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Associer la matière à une classe et enseignant
                                IconButton(
                                  icon: const Icon(Icons.link_outlined, size: 22),
                                  color: AppConstants.secondaryColor,
                                  tooltip: 'Affecter à une classe et un enseignant',
                                  onPressed: () => _showAssignSubjectDialog(sub),
                                ),
                                // Modifier
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  color: AppConstants.primaryColor,
                                  tooltip: 'Modifier la matière',
                                  onPressed: () => _showSubjectDialog(subject: sub),
                                ),
                                // Supprimer
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  color: AppConstants.statusAbsent,
                                  tooltip: 'Supprimer la matière',
                                  onPressed: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Supprimer la matière ?'),
                                        content: Text('Supprimer "${sub.name}" ?\nAttention : une matière affectée à un cours ne peut pas être supprimée.'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                                          ElevatedButton(
                                            onPressed: () => Navigator.pop(ctx, true),
                                            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.statusAbsent),
                                            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed == true && mounted) {
                                      final ok = await provider.deleteSubject(sub.id);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(ok ? 'Matière supprimée' : (provider.errorMessage ?? 'Erreur')),
                                          backgroundColor: ok ? AppConstants.statusPresent : AppConstants.statusAbsent,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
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
