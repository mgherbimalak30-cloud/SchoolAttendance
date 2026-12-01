import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../models/session_model.dart';
import '../../widgets/session_card.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/attendance_report_dialog.dart';

class DirectorSessionsScreen extends StatefulWidget {
  const DirectorSessionsScreen({super.key});

  @override
  State<DirectorSessionsScreen> createState() => _DirectorSessionsScreenState();
}

class _DirectorSessionsScreenState extends State<DirectorSessionsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late DateTime _selectedWeekStart;
  String? _selectedStatus;
  int? _selectedClassId;
  int? _selectedTeacherId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final now = DateTime.now();
    _selectedWeekStart = _getMonday(now);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<DirectorProvider>();
      p.loadClasses();
      p.loadSubjects();
      p.loadTeachers();
      _refreshData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  DateTime _getMonday(DateTime d) {
    return DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
  }

  String _formatDate(DateTime d) {
    return DateFormat('yyyy-MM-dd').format(d);
  }

  String _formatDayMonthFr(DateTime d) {
    const months = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
    return '${d.day} ${months[d.month - 1]}';
  }

  void _refreshData() {
    final p = context.read<DirectorProvider>();
    final startDate = _formatDate(_selectedWeekStart);
    final endDate = _formatDate(_selectedWeekStart.add(const Duration(days: 6)));

    p.loadTimetable(
      startDate: startDate,
      endDate: endDate,
      classId: _selectedClassId,
      teacherId: _selectedTeacherId,
      status: _selectedStatus,
    );

    p.loadSessions(
      classId: _selectedClassId,
      teacherId: _selectedTeacherId,
      status: _selectedStatus,
    );
  }

  void _changeWeek(int deltaDays) {
    setState(() {
      _selectedWeekStart = _selectedWeekStart.add(Duration(days: deltaDays));
    });
    _refreshData();
  }

  void _goToCurrentWeek() {
    setState(() {
      _selectedWeekStart = _getMonday(DateTime.now());
    });
    _refreshData();
  }

  Future<void> _showDuplicateWeekDialog() async {
    int weeksCount = 1;
    bool isDuplicating = false;
    final weekEnd = _selectedWeekStart.add(const Duration(days: 6));
    final sourceLabel = '${_formatDayMonthFr(_selectedWeekStart)} au ${_formatDayMonthFr(weekEnd)}';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDupState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.copy_all_outlined, color: AppConstants.secondaryColor),
              SizedBox(width: 10),
              Expanded(child: Text('Répéter cet emploi du temps', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dupliquer toutes les séances actives de la semaine du $sourceLabel vers les semaines suivantes (les créneaux déjà occupés seront ignorés).',
                style: const TextStyle(fontSize: 13, color: AppConstants.textSecondary),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: weeksCount,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Nombre de semaines suivantes *',
                  prefixIcon: Icon(Icons.repeat_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Semaine suivante uniquement (+1 semaine)')),
                  DropdownMenuItem(value: 2, child: Text('Les 2 semaines suivantes')),
                  DropdownMenuItem(value: 4, child: Text('Les 4 semaines suivantes (1 mois)')),
                  DropdownMenuItem(value: 8, child: Text('Les 8 semaines suivantes (2 mois)')),
                ],
                onChanged: isDuplicating ? null : (v) => setDupState(() => weeksCount = v ?? 1),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isDuplicating ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton.icon(
              onPressed: isDuplicating
                  ? null
                  : () async {
                      setDupState(() => isDuplicating = true);
                      final provider = context.read<DirectorProvider>();
                      final msg = await provider.duplicateWeekTimetable(
                        sourceWeekStart: _formatDate(_selectedWeekStart),
                        weeksCount: weeksCount,
                        classId: _selectedClassId,
                        teacherId: _selectedTeacherId,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg ?? (provider.errorMessage ?? 'Erreur lors de la duplication')),
                          backgroundColor: msg != null ? AppConstants.statusPresent : AppConstants.statusAbsent,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                      if (msg != null) {
                        _changeWeek(7);
                      }
                    },
              icon: isDuplicating
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.copy_all_outlined, size: 18),
              label: const Text('Dupliquer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSessionFormDialog({SessionModel? existing}) async {
    final provider = context.read<DirectorProvider>();
    // Toujours rafraîchir les classes, matières et enseignants depuis la base de données
    await Future.wait([
      provider.loadClasses(),
      provider.loadSubjects(),
      provider.loadTeachers(),
    ]);
    if (!mounted) return;

    final classes = provider.classes;
    final subjects = provider.subjects;
    final teachers = provider.teachers;

    if (classes.isEmpty || subjects.isEmpty || teachers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez d\'abord vous assurer d\'avoir au moins une classe, une matière et un enseignant enregistrés.'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final isEditing = existing != null;

    int? classId = existing?.schoolClass?.id ?? _selectedClassId ?? classes.first.id;
    if (!classes.any((c) => c.id == classId)) classId = classes.first.id;

    int? subjectId = existing?.subject?.id ?? subjects.first.id;
    if (!subjects.any((s) => s.id == subjectId)) subjectId = subjects.first.id;

    int? teacherId = (existing?.teacher?['id'] as int?) ?? _selectedTeacherId ?? (teachers.first['id'] as int?);
    if (!teachers.any((t) => t['id'] == teacherId)) teacherId = teachers.first['id'] as int?;

    DateTime sessionDate = existing != null ? DateTime.tryParse(existing.date) ?? DateTime.now() : DateTime.now();
    final dateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(sessionDate));
    final initialStart = (existing != null && existing.startTime.length >= 5) ? existing.startTime.substring(0, 5) : '08:30';
    final initialEnd = (existing != null && existing.endTime.length >= 5) ? existing.endTime.substring(0, 5) : '10:30';
    final startTimeCtrl = TextEditingController(text: initialStart);
    final endTimeCtrl = TextEditingController(text: initialEnd);
    final roomCtrl = TextEditingController(text: existing?.room ?? 'Salle 101');
    String status = existing?.status ?? 'PLANIFIEE';
    int repeatWeeks = 1;

    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(isEditing ? 'Modifier la séance' : 'Planifier une nouvelle séance'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Classe
                    DropdownButtonFormField<int>(
                      value: classId,
                      decoration: const InputDecoration(labelText: 'Classe concernée *', prefixIcon: Icon(Icons.class_outlined)),
                      items: classes
                          .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.level})')))
                          .toList(),
                      onChanged: (v) => setDialogState(() => classId = v),
                      validator: (v) => v == null ? 'Classe obligatoire' : null,
                    ),
                    const SizedBox(height: 12),
                    // Matière
                    DropdownButtonFormField<int>(
                      value: subjectId,
                      decoration: const InputDecoration(labelText: 'Matière enseignée *', prefixIcon: Icon(Icons.book_outlined)),
                      items: subjects
                          .map((s) => DropdownMenuItem(value: s.id, child: Text('${s.name} (${s.code})')))
                          .toList(),
                      onChanged: (v) => setDialogState(() => subjectId = v),
                      validator: (v) => v == null ? 'Matière obligatoire' : null,
                    ),
                    const SizedBox(height: 12),
                    // Enseignant
                    DropdownButtonFormField<int>(
                      value: teacherId,
                      decoration: const InputDecoration(labelText: 'Enseignant responsable *', prefixIcon: Icon(Icons.person_outline)),
                      items: teachers.map((t) {
                        final tId = t['id'] as int;
                        final name = t['name'] ?? 'Enseignant #$tId';
                        final spec = t['specialty'] != null ? ' - ${t['specialty']}' : '';
                        return DropdownMenuItem(value: tId, child: Text('$name$spec', overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: (v) => setDialogState(() => teacherId = v),
                      validator: (v) => v == null ? 'Enseignant obligatoire' : null,
                    ),
                    const SizedBox(height: 12),
                    // Date
                    TextFormField(
                      controller: dateCtrl,
                      readOnly: true,
                      decoration: const InputDecoration(labelText: 'Date de la séance *', prefixIcon: Icon(Icons.calendar_month_outlined)),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: sessionDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2028),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            sessionDate = picked;
                            dateCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    // Horaires
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: startTimeCtrl,
                            decoration: const InputDecoration(labelText: 'Début (HH:mm) *', prefixIcon: Icon(Icons.schedule)),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'Requis';
                              if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(v.trim())) return 'Format HH:mm';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: endTimeCtrl,
                            decoration: const InputDecoration(labelText: 'Fin (HH:mm) *', prefixIcon: Icon(Icons.schedule)),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'Requis';
                              if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(v.trim())) return 'Format HH:mm';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Salle
                    TextFormField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(labelText: 'Salle de cours *', prefixIcon: Icon(Icons.room_outlined)),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Salle obligatoire' : null,
                    ),
                    if (!isEditing) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: repeatWeeks,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Répétition hebdomadaire',
                          prefixIcon: Icon(Icons.repeat_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1 semaine (séance unique)')),
                          DropdownMenuItem(value: 2, child: Text('Répéter sur 2 semaines')),
                          DropdownMenuItem(value: 4, child: Text('Répéter sur 4 semaines (1 mois)')),
                          DropdownMenuItem(value: 8, child: Text('Répéter sur 8 semaines (2 mois)')),
                          DropdownMenuItem(value: 12, child: Text('Répéter sur 12 semaines (1 semestre)')),
                        ],
                        onChanged: (v) => setDialogState(() => repeatWeeks = v ?? 1),
                      ),
                    ],
                    if (isEditing) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: status,
                        decoration: const InputDecoration(labelText: 'Statut de la séance', prefixIcon: Icon(Icons.flag_outlined)),
                        items: const [
                          DropdownMenuItem(value: 'PLANIFIEE', child: Text('Planifiée')),
                          DropdownMenuItem(value: 'EFFECTUEE', child: Text('Effectuée')),
                          DropdownMenuItem(value: 'ANNULEE', child: Text('Annulée')),
                        ],
                        onChanged: (v) => setDialogState(() => status = v ?? 'PLANIFIEE'),
                      ),
                    ],
                  ],
                ),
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

                      final start = startTimeCtrl.text.trim();
                      final end = endTimeCtrl.text.trim();
                      if (end.compareTo(start) <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('L\'heure de fin doit être postérieure à l\'heure de début.'),
                            backgroundColor: AppConstants.statusAbsent,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSubmitting = true);

                      final data = {
                        'class_id': classId,
                        'subject_id': subjectId,
                        'teacher_id': teacherId,
                        'session_date': dateCtrl.text.trim(),
                        'start_time': start,
                        'end_time': end,
                        'room': roomCtrl.text.trim(),
                        'status': status,
                        if (!isEditing) 'repeat_weeks': repeatWeeks,
                      };

                      bool ok;
                      if (isEditing) {
                        ok = await provider.updateSession(existing.id, data);
                      } else {
                        ok = await provider.createSession(data);
                      }

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? (isEditing
                                    ? 'Séance mise à jour avec succès'
                                    : (repeatWeeks > 1
                                        ? '$repeatWeeks séances hebdomadaires planifiées avec succès !'
                                        : 'Séance planifiée avec succès !'))
                                : (provider.errorMessage ?? 'Erreur lors de l\'enregistrement.'),
                          ),
                          backgroundColor: ok ? AppConstants.statusPresent : AppConstants.statusAbsent,
                          duration: const Duration(seconds: 4),
                        ),
                      );

                      _refreshData();
                    },
              child: isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(isEditing ? 'Enregistrer' : 'Planifier'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteSession(SessionModel s) async {
    final provider = context.read<DirectorProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la séance ?'),
        content: Text(
          'Supprimer définitivement la séance de "${s.subject?.name ?? 'cours'}" du ${s.date} ?\nAttention : s\'il y a déjà eu un émargement, vous devez plutôt l\'annuler.',
        ),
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
      final ok = await provider.deleteSession(s.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Séance supprimée avec succès' : (provider.errorMessage ?? 'Erreur lors de la suppression')),
          backgroundColor: ok ? AppConstants.statusPresent : AppConstants.statusAbsent,
        ),
      );
      _refreshData();
    }
  }

  void _confirmCancelSession(SessionModel s) async {
    final provider = context.read<DirectorProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la séance ?'),
        content: Text('Annuler la séance de "${s.subject?.name ?? 'cours'}" du ${s.date} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.statusAbsent),
            child: const Text('Annuler la séance', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final ok = await provider.cancelSession(s.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Séance annulée' : (provider.errorMessage ?? 'Erreur')),
          backgroundColor: ok ? AppConstants.statusPresent : AppConstants.statusAbsent,
        ),
      );
      _refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final classes = provider.classes;
    final teachers = provider.teachers;

    final weekEnd = _selectedWeekStart.add(const Duration(days: 6));
    final weekTitle = 'Semaine du ${_formatDayMonthFr(_selectedWeekStart)} au ${_formatDayMonthFr(weekEnd)} ${weekEnd.year}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emploi du Temps & Séances'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppConstants.secondaryColor,
          unselectedLabelColor: AppConstants.textSecondary,
          indicatorColor: AppConstants.secondaryColor,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.calendar_view_week_outlined), text: 'Tableau Hebdomadaire'),
            Tab(icon: Icon(Icons.list_alt_outlined), text: 'Toutes les Séances'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Exporter les rapports d\'assiduité (PDF/Excel)',
            onPressed: () => AttendanceReportDialog.show(context, isTeacher: false),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _refreshData,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_director_sessions',
        onPressed: () => _showSessionFormDialog(),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Planifier une séance', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppConstants.secondaryColor,
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && provider.sessions.isEmpty && provider.timetable.isEmpty,
        child: Column(
          children: [
            // Barre de filtres supérieurs (Semaine, Classe, Enseignant, Statut)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.white,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Sélecteur de semaine
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => _changeWeek(-7),
                        tooltip: 'Semaine précédente',
                        splashRadius: 18,
                      ),
                      Text(
                        weekTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.secondaryColor),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => _changeWeek(7),
                        tooltip: 'Semaine suivante',
                        splashRadius: 18,
                      ),
                      TextButton.icon(
                        onPressed: _goToCurrentWeek,
                        icon: const Icon(Icons.today, size: 16),
                        label: const Text('Cette semaine', style: TextStyle(fontSize: 12)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _showDuplicateWeekDialog,
                        icon: const Icon(Icons.copy_all_outlined, size: 16),
                        label: const Text('Répéter la semaine', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppConstants.secondaryColor,
                          side: const BorderSide(color: AppConstants.secondaryColor),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                      ),
                    ],
                  ),
                  // Filtre par classe
                  DropdownButton<int?>(
                    value: classes.any((c) => c.id == _selectedClassId) ? _selectedClassId : null,
                    hint: const Text('Toutes les classes'),
                    underline: const SizedBox(),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Toutes les classes')),
                      ...classes.map((c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name))),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedClassId = val);
                      _refreshData();
                    },
                  ),
                  // Filtre par enseignant
                  DropdownButton<int?>(
                    value: teachers.any((t) => t['id'] == _selectedTeacherId) ? _selectedTeacherId : null,
                    hint: const Text('Tous les enseignants'),
                    underline: const SizedBox(),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Tous les enseignants')),
                      ...teachers.map((t) => DropdownMenuItem<int?>(value: t['id'] as int, child: Text(t['name'] ?? 'Enseignant'))),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedTeacherId = val);
                      _refreshData();
                    },
                  ),
                  // Filtre par statut
                  DropdownButton<String?>(
                    value: _selectedStatus,
                    hint: const Text('Tous les statuts'),
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem<String?>(value: null, child: Text('Tous les statuts')),
                      DropdownMenuItem<String?>(value: 'PLANIFIEE', child: Text('Planifiées')),
                      DropdownMenuItem<String?>(value: 'EFFECTUEE', child: Text('Effectuées')),
                      DropdownMenuItem<String?>(value: 'ANNULEE', child: Text('Annulées')),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedStatus = val);
                      _refreshData();
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Contenu des onglets
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildWeeklyTimetableView(provider.timetable),
                  _buildDetailedSessionsList(provider.sessions),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vue 1 : Tableau hebdomadaire (Grille Lundi -> Samedi)
  Widget _buildWeeklyTimetableView(List<SessionModel> sessions) {
    const days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return SingleChildScrollView(
          scrollDirection: isDesktop ? Axis.vertical : Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(6, (dayIndex) {
              final dayDate = _selectedWeekStart.add(Duration(days: dayIndex));
              final dayDateStr = _formatDate(dayDate);
              final daySessions = sessions.where((s) => s.date == dayDateStr).toList()
                ..sort((a, b) => a.startTime.compareTo(b.startTime));

              final isToday = _formatDate(DateTime.now()) == dayDateStr;

              final columnCard = Container(
                width: isDesktop ? null : 220,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isToday ? AppConstants.secondaryColor.withOpacity(0.04) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isToday ? AppConstants.secondaryColor.withOpacity(0.4) : AppConstants.dividerColor,
                    width: isToday ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // En-tête du jour
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: isToday ? AppConstants.secondaryColor : const Color(0xFFF8FAFC),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            days[dayIndex],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isToday ? Colors.white : AppConstants.textPrimary,
                            ),
                          ),
                          Text(
                            _formatDayMonthFr(dayDate),
                            style: TextStyle(
                              fontSize: 11,
                              color: isToday ? Colors.white70 : AppConstants.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    // Liste des séances du jour
                    Container(
                      constraints: const BoxConstraints(minHeight: 380),
                      padding: const EdgeInsets.all(8),
                      child: daySessions.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.only(top: 40),
                                child: Text('Aucun cours', style: TextStyle(color: Colors.grey, fontSize: 11)),
                              ),
                            )
                          : Column(
                              children: daySessions.map((s) => _buildTimetableSessionCard(s)).toList(),
                            ),
                    ),
                  ],
                ),
              );

              return isDesktop ? Expanded(child: columnCard) : columnCard;
            }),
          ),
        );
      },
    );
  }

  Widget _buildTimetableSessionCard(SessionModel s) {
    Color statusColor;
    if (s.isCompleted) {
      statusColor = AppConstants.statusPresent;
    } else if (s.isCancelled) {
      statusColor = AppConstants.statusAbsent;
    } else {
      statusColor = AppConstants.secondaryColor;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Heure et statut
          Wrap(
            spacing: 6,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${s.startTime.length >= 5 ? s.startTime.substring(0, 5) : s.startTime} - ${s.endTime.length >= 5 ? s.endTime.substring(0, 5) : s.endTime}',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: statusColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                child: Text(
                  s.status,
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Matière
          Text(
            s.subject?.name ?? 'Matière',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          // Classe
          Row(
            children: [
              const Icon(Icons.class_outlined, size: 12, color: AppConstants.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  s.schoolClass?.name ?? 'Classe',
                  style: const TextStyle(fontSize: 10, color: AppConstants.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          // Enseignant
          Row(
            children: [
              const Icon(Icons.person_outline, size: 12, color: AppConstants.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  s.teacherName,
                  style: const TextStyle(fontSize: 10, color: AppConstants.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          // Salle
          if (s.room.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.room_outlined, size: 12, color: AppConstants.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    s.room,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppConstants.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 4),
          // Boutons d'actions rapides
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              InkWell(
                onTap: () => _showSessionFormDialog(existing: s),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(Icons.edit_outlined, size: 16, color: AppConstants.primaryColor),
                ),
              ),
              const SizedBox(width: 8),
              if (s.isPlanned)
                InkWell(
                  onTap: () => _confirmCancelSession(s),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(Icons.cancel_outlined, size: 16, color: Color(0xFFE65100)),
                  ),
                ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _confirmDeleteSession(s),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(Icons.delete_outline, size: 16, color: AppConstants.statusAbsent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Vue 2 : Liste détaillée de toutes les séances
  Widget _buildDetailedSessionsList(List<SessionModel> sessions) {
    if (sessions.isEmpty) {
      return const EmptyState(
        message: 'Aucune séance correspondant aux filtres.',
        icon: Icons.calendar_month_outlined,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sessions.length,
      itemBuilder: (ctx, i) {
        final s = sessions[i];
        return SessionCard(
          session: s,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: AppConstants.primaryColor,
                tooltip: 'Modifier',
                onPressed: () => _showSessionFormDialog(existing: s),
              ),
              if (s.isPlanned)
                IconButton(
                  icon: const Icon(Icons.cancel_outlined, size: 20),
                  color: const Color(0xFFE65100),
                  tooltip: 'Annuler la séance',
                  onPressed: () => _confirmCancelSession(s),
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: AppConstants.statusAbsent,
                tooltip: 'Supprimer',
                onPressed: () => _confirmDeleteSession(s),
              ),
            ],
          ),
        );
      },
    );
  }
}
