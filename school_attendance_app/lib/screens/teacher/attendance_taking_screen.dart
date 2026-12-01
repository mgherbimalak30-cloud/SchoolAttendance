import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/teacher_provider.dart';
import '../../widgets/loading_overlay.dart';
import '../../models/session_model.dart';

class AttendanceTakingScreen extends StatefulWidget {
  const AttendanceTakingScreen({super.key});

  @override
  State<AttendanceTakingScreen> createState() => _AttendanceTakingScreenState();
}

class _AttendanceTakingScreenState extends State<AttendanceTakingScreen> {
  late SessionModel _session;
  bool _initialized = false;
  bool _isSubmitting = false;

  // Map: student_id -> status ('PRESENT', 'ABSENT', 'RETARD')
  final Map<int, String> _statusMap = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _session = ModalRoute.of(context)!.settings.arguments as SessionModel;
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadRoster();
      });
    }
  }

  List<Map<String, dynamic>> _extractStudents(Map<String, dynamic>? rosterData) {
    if (rosterData == null) return [];
    final rawRoster = rosterData['roster'] as List? ?? [];
    if (rawRoster.isNotEmpty && rawRoster.first is Map && (rawRoster.first as Map).containsKey('student')) {
      final List<Map<String, dynamic>> list = [];
      for (final item in rawRoster) {
        if (item is Map && item['student'] is Map) {
          list.add(Map<String, dynamic>.from(item['student'] as Map));
        }
      }
      return list;
    }
    return (rosterData['students'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> _loadRoster() async {
    final provider = context.read<TeacherProvider>();
    await provider.loadSessionRoster(_session.id);
    final students = _extractStudents(provider.rosterData);
    // Initialiser tout le monde à PRESENT
    for (final s in students) {
      final id = s['id'] as int? ?? 0;
      if (id > 0 && !_statusMap.containsKey(id)) {
        _statusMap[id] = 'PRESENT';
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);

    final records = _statusMap.entries.map((e) => {
      'student_id': e.key,
      'status': e.value,
    }).toList();

    final success = await context.read<TeacherProvider>().recordAttendances(_session.id, records);
    setState(() => _isSubmitting = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Présences enregistrées avec succès'),
          backgroundColor: AppConstants.statusPresent,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<TeacherProvider>().errorMessage ?? 'Erreur'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final students = _extractStudents(provider.rosterData);

    return Scaffold(
      appBar: AppBar(
        title: Text('Présences — ${_session.subject?.name ?? ''}'),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                for (final k in _statusMap.keys.toList()) {
                  _statusMap[k] = 'PRESENT';
                }
              });
            },
            child: const Text('Tous présents', style: TextStyle(color: AppConstants.accentColor)),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: _isSubmitting,
        child: Column(
          children: [
            // Info séance
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppConstants.accentColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppConstants.accentColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${_session.date} | ${_session.startTime} → ${_session.endTime} | ${_session.schoolClass?.name ?? ''}',
                      style: const TextStyle(color: AppConstants.accentColor, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            // Légende
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Legend(label: 'Présent', color: AppConstants.statusPresent),
                  _Legend(label: 'Absent', color: AppConstants.statusAbsent),
                  _Legend(label: 'Retard', color: AppConstants.statusLate),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: provider.isLoading && students.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: students.length,
                      itemBuilder: (ctx, i) {
                        final student = students[i];
                        final studentId = student['id'] as int? ?? 0;
                        final name = student['name'] ?? student['user']?['name'] ?? 'Étudiant $i';
                        final studentNum = student['student_number'] ?? student['matricule'];
                        final currentStatus = _statusMap[studentId] ?? 'PRESENT';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppConstants.cardColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _borderColor(currentStatus),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: _borderColor(currentStatus).withOpacity(0.1),
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                                  style: TextStyle(
                                    color: _borderColor(currentStatus),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    if (studentNum != null && studentNum.toString().isNotEmpty)
                                      Text(
                                        studentNum.toString(),
                                        style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                                      ),
                                  ],
                                ),
                              ),
                              // Boutons statut
                              _StatusButton(
                                label: 'P',
                                tooltip: 'Présent',
                                selected: currentStatus == 'PRESENT',
                                color: AppConstants.statusPresent,
                                onTap: () => setState(() => _statusMap[studentId] = 'PRESENT'),
                              ),
                              const SizedBox(width: 6),
                              _StatusButton(
                                label: 'A',
                                tooltip: 'Absent',
                                selected: currentStatus == 'ABSENT',
                                color: AppConstants.statusAbsent,
                                onTap: () => setState(() => _statusMap[studentId] = 'ABSENT'),
                              ),
                              const SizedBox(width: 6),
                              _StatusButton(
                                label: 'R',
                                tooltip: 'Retard',
                                selected: currentStatus == 'RETARD',
                                color: AppConstants.statusLate,
                                onTap: () => setState(() => _statusMap[studentId] = 'RETARD'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            // Bouton valider
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting || students.isEmpty ? null : _submit,
                  icon: const Icon(Icons.save_outlined),
                  label: Text('Valider ${_statusMap.length} présence(s)'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.accentColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _borderColor(String status) {
    switch (status) {
      case 'PRESENT': return AppConstants.statusPresent;
      case 'ABSENT': return AppConstants.statusAbsent;
      case 'RETARD': return AppConstants.statusLate;
      default: return AppConstants.dividerColor;
    }
  }
}

class _StatusButton extends StatelessWidget {
  final String label;
  final String tooltip;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusButton({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: selected ? color : color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;

  const _Legend({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14, height: 14,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary)),
      ],
    );
  }
}
