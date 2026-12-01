import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/attendance_report_dialog.dart';
import '../../models/school_class_model.dart';

class DirectorClassesScreen extends StatefulWidget {
  final bool embedded;
  const DirectorClassesScreen({super.key, this.embedded = false});

  @override
  State<DirectorClassesScreen> createState() => _DirectorClassesScreenState();
}

class _DirectorClassesScreenState extends State<DirectorClassesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadClasses();
      context.read<DirectorProvider>().loadStudents();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showClassDialog({SchoolClassModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final levelCtrl = TextEditingController(text: existing?.level ?? '');
    final yearCtrl = TextEditingController(
      text: (existing != null && existing.academicYear.isNotEmpty) ? existing.academicYear : '2024-2025',
    );
    final formKey = GlobalKey<FormState>();
    final isEditing = existing != null;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(isEditing ? 'Modifier la classe' : 'Nouvelle classe'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la classe *',
                    hintText: 'ex: L1 Informatique, L3 Génie Logiciel',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Nom obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: levelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Niveau académique *',
                    hintText: 'ex: Licence 1, Licence 3, Master 1',
                    prefixIcon: Icon(Icons.layers_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Niveau obligatoire' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: yearCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Année universitaire *',
                    hintText: 'ex: 2024-2025',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Année obligatoire' : null,
                ),
              ],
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
                      final provider = context.read<DirectorProvider>();
                      final data = {
                        'name': nameCtrl.text.trim(),
                        'level': levelCtrl.text.trim(),
                        'academic_year': yearCtrl.text.trim(),
                      };
                      bool success;
                      if (isEditing) {
                        success = await provider.updateClass(existing.id, data);
                      } else {
                        success = await provider.createClass(data);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? (isEditing ? 'Classe mise à jour avec succès' : 'Classe créée avec succès')
                                : (provider.errorMessage ?? 'Erreur'),
                          ),
                          backgroundColor: success ? AppConstants.statusPresent : AppConstants.statusAbsent,
                        ),
                      );
                      provider.loadClasses();
                    },
              child: isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(isEditing ? 'Enregistrer' : 'Créer'),
            ),
          ],
        ),
      ),
    );
  }

  /// Dialogue "Voir les étudiants" d'une classe avec recherche, transfert et retrait
  Future<void> _showClassStudentsDialog(SchoolClassModel schoolClass) async {
    final provider = context.read<DirectorProvider>();
    List<dynamic> studentsList = await provider.getClassStudents(schoolClass.id);
    if (!mounted) return;

    String searchFilter = '';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDetailState) {
          final filtered = searchFilter.isEmpty
              ? studentsList
              : studentsList.where((s) {
                  final name = (s['name'] ?? '').toString().toLowerCase();
                  final num = (s['student_number'] ?? '').toString().toLowerCase();
                  final email = (s['email'] ?? '').toString().toLowerCase();
                  final q = searchFilter.toLowerCase();
                  return name.contains(q) || num.contains(q) || email.contains(q);
                }).toList();

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppConstants.secondaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.people_outline, color: AppConstants.secondaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(schoolClass.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        '${studentsList.length} étudiant(s) inscrit(s) • ${schoolClass.level} • ${schoolClass.academicYear}',
                        style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 580,
              height: 440,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Filtrer par nom, matricule ou email...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: AppConstants.surfaceColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                    onChanged: (v) => setDetailState(() => searchFilter = v.trim()),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              studentsList.isEmpty
                                  ? 'Aucun étudiant inscrit dans cette classe pour le moment.'
                                  : 'Aucun étudiant ne correspond à votre recherche.',
                              style: const TextStyle(color: AppConstants.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, idx) {
                              final st = filtered[idx] as Map<String, dynamic>;
                              final studentId = (st['student_id'] ?? st['id']) as int;
                              final name = (st['name'] ?? 'Sans nom').toString();
                              final number = (st['student_number'] ?? '').toString();
                              final email = (st['email'] ?? '').toString();

                              return ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 17,
                                  backgroundColor: AppConstants.primaryColor.withValues(alpha: 0.1),
                                  child: Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'E',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppConstants.primaryColor,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                subtitle: Text(
                                  '${number.isNotEmpty ? '$number • ' : ''}$email',
                                  style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Transférer vers une autre classe
                                    IconButton(
                                      icon: const Icon(Icons.swap_horiz, size: 20, color: AppConstants.primaryColor),
                                      tooltip: 'Transférer vers une autre classe',
                                      onPressed: () async {
                                        final transferred = await _showTransferStudentDialog(
                                          studentId: studentId,
                                          studentName: name,
                                          currentClass: schoolClass,
                                        );
                                        if (transferred == true && ctx.mounted) {
                                          final refreshed = await provider.getClassStudents(schoolClass.id);
                                          setDetailState(() => studentsList = refreshed);
                                        }
                                      },
                                    ),
                                    // Retirer de la classe
                                    IconButton(
                                      icon: const Icon(Icons.person_remove_outlined, size: 19, color: AppConstants.statusAbsent),
                                      tooltip: 'Retirer de la classe',
                                      onPressed: () async {
                                        final confirm = await showDialog<bool>(
                                          context: ctx,
                                          builder: (c) => AlertDialog(
                                            title: const Text('Retirer l\'étudiant ?'),
                                            content: Text('Voulez-vous retirer $name de la classe ${schoolClass.name} ?'),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
                                              ElevatedButton(
                                                onPressed: () => Navigator.pop(c, true),
                                                style: ElevatedButton.styleFrom(backgroundColor: AppConstants.statusAbsent),
                                                child: const Text('Retirer', style: TextStyle(color: Colors.white)),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          final ok = await provider.removeStudentFromClass(schoolClass.id, studentId);
                                          if (ok && ctx.mounted) {
                                            final refreshed = await provider.getClassStudents(schoolClass.id);
                                            setDetailState(() => studentsList = refreshed);
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text('$name a été retiré de ${schoolClass.name}.'),
                                                  backgroundColor: AppConstants.statusPresent,
                                                ),
                                              );
                                            }
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _showAssignStudentsDialog(initialClass: schoolClass);
                },
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Ajouter des étudiants'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.secondaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fermer'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Dialogue de transfert d'un étudiant vers une autre classe existante
  Future<bool?> _showTransferStudentDialog({
    required int studentId,
    required String studentName,
    required SchoolClassModel currentClass,
  }) async {
    final provider = context.read<DirectorProvider>();
    final otherClasses = provider.classes.where((c) => c.id != currentClass.id).toList();

    if (otherClasses.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucune autre classe disponible pour un transfert. Créez d\'abord une autre classe.'),
            backgroundColor: AppConstants.statusLate,
          ),
        );
      }
      return false;
    }

    int? targetClassId = otherClasses.first.id;
    bool isSaving = false;

    return showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setTransferState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Transférer l\'étudiant'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Étudiant : $studentName', style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('Classe actuelle : ${currentClass.name}', style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary)),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: targetClassId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Nouvelle classe *',
                  prefixIcon: Icon(Icons.class_outlined),
                ),
                items: otherClasses
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.name} (${c.level} • ${c.academicYear})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setTransferState(() => targetClassId = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton.icon(
              onPressed: (isSaving || targetClassId == null)
                  ? null
                  : () async {
                      setTransferState(() => isSaving = true);
                      final target = otherClasses.firstWhere((c) => c.id == targetClassId);
                      final msg = await provider.transferStudentClass(
                        studentId,
                        target.id,
                        academicYear: target.academicYear.isNotEmpty ? target.academicYear : '2024-2025',
                      );
                      if (ctx.mounted) Navigator.pop(ctx, msg != null);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg ?? (provider.errorMessage ?? 'Erreur lors du transfert')),
                          backgroundColor: msg != null ? AppConstants.statusPresent : AppConstants.statusAbsent,
                        ),
                      );
                    },
              icon: isSaving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.swap_horiz, size: 18),
              label: const Text('Confirmer le transfert'),
            ),
          ],
        ),
      ),
    );
  }

  /// Interface complète "Ajouter des étudiants à une classe"
  Future<void> _showAssignStudentsDialog({SchoolClassModel? initialClass}) async {
    final provider = context.read<DirectorProvider>();
    if (provider.classes.isEmpty) {
      await provider.loadClasses();
    }
    if (!mounted) return;

    final classes = provider.classes;
    if (classes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez d\'abord créer au moins une classe.'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
      return;
    }

    SchoolClassModel selectedClass = initialClass != null && classes.any((c) => c.id == initialClass.id)
        ? classes.firstWhere((c) => c.id == initialClass.id)
        : classes.first;

    bool onlyWithoutClass = false;
    String searchFilter = '';
    bool isLoadingList = true;
    bool isSaving = false;
    List<dynamic> availableStudents = [];
    final Set<int> selectedStudentIds = {};

    // Charger la liste initiale d'étudiants non encore affectés à la classe
    availableStudents = await provider.getUnassignedStudents(
      classId: selectedClass.id,
      onlyWithoutClass: onlyWithoutClass,
    );
    isLoadingList = false;
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setAssignState) {
          Future<void> reloadCandidates() async {
            setAssignState(() {
              isLoadingList = true;
              selectedStudentIds.clear();
            });
            final list = await provider.getUnassignedStudents(
              classId: selectedClass.id,
              onlyWithoutClass: onlyWithoutClass,
            );
            if (!ctx.mounted) return;
            setAssignState(() {
              availableStudents = list;
              isLoadingList = false;
            });
          }

          final filtered = searchFilter.isEmpty
              ? availableStudents
              : availableStudents.where((s) {
                  final name = (s['name'] ?? '').toString().toLowerCase();
                  final number = (s['student_number'] ?? '').toString().toLowerCase();
                  final email = (s['email'] ?? '').toString().toLowerCase();
                  final q = searchFilter.toLowerCase();
                  return name.contains(q) || number.contains(q) || email.contains(q);
                }).toList();

          final allFilteredSelected =
              filtered.isNotEmpty && filtered.every((s) => selectedStudentIds.contains(s['id'] as int));

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppConstants.secondaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.person_add_alt_1_outlined, color: AppConstants.secondaryColor),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Ajouter des étudiants à une classe', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            content: SizedBox(
              width: 560,
              height: 490,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Sélecteur de classe existante
                  DropdownButtonFormField<int>(
                    initialValue: selectedClass.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Classe de destination *',
                      prefixIcon: Icon(Icons.class_outlined),
                      isDense: true,
                    ),
                    items: classes
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              '${c.name} (${c.level} • ${c.academicYear})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: isSaving
                        ? null
                        : (newClassId) {
                            if (newClassId == null || newClassId == selectedClass.id) return;
                            selectedClass = classes.firstWhere((c) => c.id == newClassId);
                            reloadCandidates();
                          },
                  ),
                  const SizedBox(height: 12),
                  // 2. Recherche par nom, prénom ou matricule
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Rechercher un étudiant par nom, prénom ou matricule...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: AppConstants.surfaceColor,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                    onChanged: (val) => setAssignState(() => searchFilter = val.trim()),
                  ),
                  const SizedBox(height: 8),
                  // 3. Filtre "Sans classe uniquement" + Tout sélectionner
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: const Text('Uniquement sans classe', style: TextStyle(fontSize: 12)),
                        selected: onlyWithoutClass,
                        onSelected: isSaving
                            ? null
                            : (val) {
                                onlyWithoutClass = val;
                                reloadCandidates();
                              },
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${selectedStudentIds.length} sélectionné(s)',
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppConstants.secondaryColor, fontSize: 12),
                          ),
                          if (filtered.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                setAssignState(() {
                                  if (allFilteredSelected) {
                                    for (final s in filtered) {
                                      selectedStudentIds.remove(s['id'] as int);
                                    }
                                  } else {
                                    for (final s in filtered) {
                                      selectedStudentIds.add(s['id'] as int);
                                    }
                                  }
                                });
                              },
                              child: Text(
                                allFilteredSelected ? 'Tout désélectionner' : 'Tout sélectionner',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  // 4. Liste des étudiants disponibles (non inscrits dans cette classe)
                  Expanded(
                    child: isLoadingList
                        ? const Center(child: CircularProgressIndicator())
                        : filtered.isEmpty
                            ? Center(
                                child: Text(
                                  availableStudents.isEmpty
                                      ? 'Tous les étudiants sont déjà affectés à ${selectedClass.name}.'
                                      : 'Aucun étudiant ne correspond à votre recherche.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppConstants.textSecondary),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const Divider(height: 1),
                                itemBuilder: (context, idx) {
                                  final st = filtered[idx] as Map<String, dynamic>;
                                  final stId = st['id'] as int;
                                  final name = (st['name'] ?? 'Sans nom').toString();
                                  final number = (st['student_number'] ?? '').toString();
                                  final currentClass = st['current_class'] as Map<String, dynamic>?;
                                  final currentClassName = currentClass?['name']?.toString();
                                  final isSelected = selectedStudentIds.contains(stId);

                                  return CheckboxListTile(
                                    dense: true,
                                    value: isSelected,
                                    activeColor: AppConstants.secondaryColor,
                                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                    subtitle: Text(
                                      currentClassName != null
                                          ? '$number • Actuellement dans : $currentClassName (sera transféré)'
                                          : '$number • Sans classe',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: currentClassName != null ? const Color(0xFFD97706) : AppConstants.statusPresent,
                                      ),
                                    ),
                                    onChanged: (val) {
                                      setAssignState(() {
                                        if (val == true) {
                                          selectedStudentIds.add(stId);
                                        } else {
                                          selectedStudentIds.remove(stId);
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: const Text('Annuler'),
              ),
              ElevatedButton.icon(
                onPressed: (isSaving || selectedStudentIds.isEmpty)
                    ? null
                    : () async {
                        setAssignState(() => isSaving = true);
                        final msg = await provider.assignStudentsToClass(
                          selectedClass.id,
                          selectedStudentIds.toList(),
                          academicYear: selectedClass.academicYear.isNotEmpty ? selectedClass.academicYear : '2024-2025',
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(msg ?? (provider.errorMessage ?? 'Erreur lors de l\'affectation')),
                            backgroundColor: msg != null ? AppConstants.statusPresent : AppConstants.statusAbsent,
                          ),
                        );
                      },
                icon: isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle_outline, size: 18),
                label: Text('Affecter les étudiants (${selectedStudentIds.length})'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final allClasses = provider.classes;
    final filteredClasses = _searchQuery.isEmpty
        ? allClasses
        : allClasses.where((c) {
            final q = _searchQuery.toLowerCase();
            return c.name.toLowerCase().contains(q) ||
                c.level.toLowerCase().contains(q) ||
                c.academicYear.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Gestion des classes'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  tooltip: 'Ajouter des étudiants à une classe',
                  onPressed: () => _showAssignStudentsDialog(),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'Nouvelle classe',
                  onPressed: () => _showClassDialog(),
                ),
              ],
            ),
      floatingActionButton: widget.embedded
          ? FloatingActionButton.extended(
              heroTag: 'fab_director_classes',
              onPressed: () => _showClassDialog(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Nouvelle classe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: AppConstants.secondaryColor,
            )
          : null,
      body: LoadingOverlay(
        isLoading: provider.isLoading && allClasses.isEmpty,
        child: Column(
          children: [
            // Barre de recherche et bouton d'affectation rapide
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Rechercher une classe par nom, niveau, année...',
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
                  if (allClasses.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showAssignStudentsDialog(),
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                      label: const Text('Affecter des étudiants'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppConstants.secondaryColor,
                        side: const BorderSide(color: AppConstants.secondaryColor),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadClasses(),
                child: filteredClasses.isEmpty && !provider.isLoading
                    ? EmptyState(
                        message: _searchQuery.isEmpty ? 'Aucune classe enregistrée' : 'Aucune classe ne correspond à la recherche',
                        icon: Icons.class_outlined,
                        onAction: _searchQuery.isEmpty ? _showClassDialog : null,
                        actionLabel: _searchQuery.isEmpty ? 'Créer une classe' : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
                        itemCount: filteredClasses.length,
                        itemBuilder: (ctx, i) {
                          final c = filteredClasses[i];
                          final count = c.activeStudentsCount ?? 0;

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showClassStudentsDialog(c),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppConstants.cardColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppConstants.dividerColor.withValues(alpha: 0.6)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: AppConstants.secondaryColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.class_outlined, color: AppConstants.secondaryColor, size: 24),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                            const SizedBox(height: 5),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              children: [
                                                if (c.level.isNotEmpty)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: AppConstants.primaryColor.withValues(alpha: 0.08),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      c.level,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w600,
                                                        color: AppConstants.primaryColor,
                                                      ),
                                                    ),
                                                  ),
                                                if (c.academicYear.isNotEmpty)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey.shade100,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      c.academicYear,
                                                      style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                                                    ),
                                                  ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: count > 0 ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    '$count étudiant(s)',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w600,
                                                      color: count > 0 ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Icônes secondaires (PDF, Modifier, Supprimer)
                                      IconButton(
                                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                                        color: const Color(0xFFDC2626),
                                        tooltip: 'Exporter le rapport d\'assiduité (PDF/Excel)',
                                        onPressed: () => AttendanceReportDialog.show(
                                          context,
                                          isTeacher: false,
                                          initialClassId: c.id,
                                          initialClassName: c.name,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, size: 20),
                                        color: AppConstants.primaryColor,
                                        tooltip: 'Modifier la classe',
                                        onPressed: () => _showClassDialog(existing: c),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, size: 20),
                                        color: AppConstants.statusAbsent,
                                        tooltip: 'Supprimer la classe',
                                        onPressed: () async {
                                          final confirmed = await showDialog<bool>(
                                            context: context,
                                            builder: (dialogCtx) => AlertDialog(
                                              title: Text('Supprimer "${c.name}" ?'),
                                              content: const Text(
                                                'Attention : cette action échouera si des étudiants sont inscrits ou si des cours sont planifiés.',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.pop(dialogCtx, false),
                                                  child: const Text('Annuler'),
                                                ),
                                                ElevatedButton(
                                                  onPressed: () => Navigator.pop(dialogCtx, true),
                                                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.statusAbsent),
                                                  child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirmed == true && mounted) {
                                            final ok = await provider.deleteClass(c.id);
                                            if (!mounted) return;
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(ok ? 'Classe supprimée' : (provider.errorMessage ?? 'Erreur')),
                                                backgroundColor: ok ? AppConstants.statusPresent : AppConstants.statusAbsent,
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(height: 1),
                                  const SizedBox(height: 10),
                                  // Boutons d'actions principaux demandés : Voir les étudiants & Ajouter des étudiants
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () => _showClassStudentsDialog(c),
                                        icon: const Icon(Icons.groups_outlined, size: 18),
                                        label: const Text('Voir les étudiants'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppConstants.primaryColor,
                                          side: BorderSide(color: AppConstants.primaryColor.withValues(alpha: 0.4)),
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        ),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: () => _showAssignStudentsDialog(initialClass: c),
                                        icon: const Icon(Icons.person_add_outlined, size: 18),
                                        label: const Text('Ajouter des étudiants'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppConstants.secondaryColor,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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
