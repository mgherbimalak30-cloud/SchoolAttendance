import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/teacher_provider.dart';
import '../../models/teacher_class_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/attendance_report_dialog.dart';

class TeacherClassesScreen extends StatefulWidget {
  final bool embedded;

  const TeacherClassesScreen({super.key, this.embedded = false});

  @override
  State<TeacherClassesScreen> createState() => _TeacherClassesScreenState();
}

class _TeacherClassesScreenState extends State<TeacherClassesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TeacherProvider>().loadCourses();
      context.read<TeacherProvider>().loadSessions();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showClassStudentsDialog(BuildContext context, TeacherClassSummary classItem) async {
    final provider = context.read<TeacherProvider>();
    // Déclencher le chargement des étudiants
    provider.loadClassStudents(classItem.id);

    await showDialog(
      context: context,
      builder: (ctx) => Consumer<TeacherProvider>(
        builder: (context, prov, child) {
          final isLoading = prov.isClassStudentsLoading(classItem.id);
          final students = prov.getClassStudents(classItem.id);

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppConstants.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.people_alt, color: AppConstants.accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        classItem.name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Niveau : ${classItem.level} • ${students?.length ?? classItem.studentsCount} étudiant(s)',
                        style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              height: 400,
              child: isLoading && (students == null || students.isEmpty)
                  ? const Center(
                      child: CircularProgressIndicator(color: AppConstants.accentColor),
                    )
                  : students == null || students.isEmpty
                      ? const Center(
                          child: EmptyState(
                            message: 'Aucun étudiant inscrit dans cette classe',
                            icon: Icons.person_off_outlined,
                          ),
                        )
                      : ListView.separated(
                          itemCount: students.length,
                          separatorBuilder: (ctx, i) => const Divider(height: 1),
                          itemBuilder: (ctx, index) {
                            final s = students[index];
                            final initial = s.name.isNotEmpty ? s.name[0].toUpperCase() : '?';
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              leading: CircleAvatar(
                                backgroundColor: AppConstants.primaryColor.withValues(alpha: 0.12),
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppConstants.primaryColor,
                                  ),
                                ),
                              ),
                              title: Text(
                                s.name,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Matricule : ${s.studentNumber}',
                                    style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                                  ),
                                  if (s.email.isNotEmpty)
                                    Text(
                                      s.email,
                                      style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                                    ),
                                ],
                              ),
                              trailing: s.phone != null && s.phone!.isNotEmpty
                                  ? Chip(
                                      avatar: const Icon(Icons.phone_outlined, size: 14, color: AppConstants.textSecondary),
                                      label: Text(s.phone!, style: const TextStyle(fontSize: 11)),
                                      padding: EdgeInsets.zero,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    )
                                  : null,
                            );
                          },
                        ),
            ),
            actions: [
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

  void _navigateToAttendanceOrSessions(BuildContext context, TeacherClassSummary classItem) {
    final provider = context.read<TeacherProvider>();
    final today = DateTime.now().toIso8601String().substring(0, 10);

    // Vérifier si une séance existe aujourd'hui pour cette classe
    final todaySession = provider.sessions.where((s) {
      final sDate = s.date;
      final classMatches = s.schoolClass?.id == classItem.id;
      return classMatches && sDate == today;
    }).firstOrNull;

    if (todaySession != null) {
      // Accès direct à l'émargement de la séance du jour
      Navigator.of(context).pushNamed(
        AppRoutes.teacherRoster,
        arguments: todaySession,
      );
    } else {
      // Basculer vers l'onglet Séances (index 2 dans TeacherShell)
      provider.setNavIndex(2);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Séances pour la classe ${classItem.name}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final allCourseAssignments = provider.courses;
    final classes = provider.teacherClasses;

    // Filtrer par recherche
    final filteredClasses = classes.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final nameMatches = c.name.toLowerCase().contains(q);
      final levelMatches = c.level.toLowerCase().contains(q);
      final subjectMatches = c.subjects.any((s) => s.name.toLowerCase().contains(q) || s.code.toLowerCase().contains(q));
      return nameMatches || levelMatches || subjectMatches;
    }).toList();

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 900;

    final content = Column(
      children: [
        // Barre de recherche
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          color: Colors.white,
          child: TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
            decoration: InputDecoration(
              hintText: 'Rechercher une classe (nom, niveau, matière)...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppConstants.surfaceColor,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ),
        const Divider(height: 1),

        // Liste / Grille des classes
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await provider.loadCourses();
              await provider.loadSessions();
            },
            child: allCourseAssignments.isEmpty && !provider.isLoading
                ? const EmptyState(
                    message: 'Aucune classe affectée\nVous n\'avez actuellement aucune classe affectée pour cette année académique.',
                    icon: Icons.school_outlined,
                  )
                : filteredClasses.isEmpty && !provider.isLoading
                    ? EmptyState(
                        message: 'Aucune classe trouvée pour « $_searchQuery »',
                        icon: Icons.search_off_outlined,
                      )
                    : isDesktop
                        ? GridView.builder(
                            padding: const EdgeInsets.all(16),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              mainAxisExtent: 220,
                            ),
                            itemCount: filteredClasses.length,
                            itemBuilder: (ctx, i) => _buildClassCard(context, filteredClasses[i]),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredClasses.length,
                            itemBuilder: (ctx, i) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildClassCard(context, filteredClasses[i]),
                            ),
                          ),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: const Text('Mes Classes')),
      body: LoadingOverlay(
        isLoading: provider.isLoading && allCourseAssignments.isEmpty,
        child: content,
      ),
    );
  }

  Widget _buildClassCard(BuildContext context, TeacherClassSummary classItem) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200, width: 1.2),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ligne d'en-tête : Nom + Badges
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppConstants.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.school, color: AppConstants.accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        classItem.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppConstants.primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Niveau : ${classItem.level}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppConstants.primaryColor,
                              ),
                            ),
                          ),
                          if (classItem.academicYear.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Text(
                              classItem.academicYear,
                              style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Effectif badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.people_outline, size: 14, color: AppConstants.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${classItem.studentsCount} étud.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Matières enseignées
            const Text(
              'Matière(s) enseignée(s) :',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.textSecondary),
            ),
            const SizedBox(height: 6),
            classItem.subjects.isEmpty
                ? const Text(
                    'Aucune matière associée',
                    style: TextStyle(fontSize: 12, color: AppConstants.textSecondary, fontStyle: FontStyle.italic),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: classItem.subjects.map((s) {
                        return Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppConstants.surfaceColor,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.menu_book_outlined, size: 12, color: AppConstants.accentColor),
                              const SizedBox(width: 4),
                              Text(
                                '${s.name} (${s.code})',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
            const SizedBox(height: 14),

            // Actions : Bouton "Étudiants", "Faire l'appel" et "Rapport"
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showClassStudentsDialog(context, classItem),
                    icon: const Icon(Icons.people_outline, size: 15),
                    label: const Text('Étudiants', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppConstants.primaryColor,
                      side: const BorderSide(color: AppConstants.primaryColor),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _navigateToAttendanceOrSessions(context, classItem),
                    icon: const Icon(Icons.how_to_reg_outlined, size: 15, color: Colors.white),
                    label: const Text('Séances / Appel', style: TextStyle(fontSize: 11, color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.accentColor,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => AttendanceReportDialog.show(
                    context,
                    isTeacher: true,
                    initialClassId: classItem.id,
                    initialClassName: classItem.name,
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFDC2626), size: 20),
                  tooltip: 'Exporter le rapport d\'assiduité (PDF/Excel)',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626).withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
