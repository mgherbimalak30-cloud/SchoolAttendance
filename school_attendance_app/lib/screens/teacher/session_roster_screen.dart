import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/teacher_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import '../../models/session_model.dart';

class SessionRosterScreen extends StatefulWidget {
  const SessionRosterScreen({super.key});

  @override
  State<SessionRosterScreen> createState() => _SessionRosterScreenState();
}

class _SessionRosterScreenState extends State<SessionRosterScreen> {
  late SessionModel _session;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _session = ModalRoute.of(context)!.settings.arguments as SessionModel;
      _initialized = true;
      context.read<TeacherProvider>().loadSessionRoster(_session.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final rosterData = provider.rosterData;
    final rawRoster = rosterData?['roster'] as List? ?? [];

    List<Map<String, dynamic>> students = [];
    Map<int, Map<String, dynamic>> attendanceMap = {};

    if (rawRoster.isNotEmpty && rawRoster.first is Map && (rawRoster.first as Map).containsKey('student')) {
      for (final item in rawRoster) {
        if (item is Map) {
          final s = Map<String, dynamic>.from(item['student'] as Map? ?? {});
          students.add(s);
          if (item['attendance'] is Map) {
            final att = Map<String, dynamic>.from(item['attendance'] as Map);
            final sId = s['id'] as int? ?? 0;
            if (sId > 0) {
              attendanceMap[sId] = att;
            }
          }
        }
      }
    } else {
      students = (rosterData?['students'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final attendances = rosterData?['attendances'] as List? ?? [];
      for (final a in attendances) {
        if (a is Map && a['student_id'] != null) {
          attendanceMap[a['student_id'] as int] = Map<String, dynamic>.from(a);
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_session.subject?.name ?? 'Liste des étudiants'),
        actions: [
          if (_session.isPlanned)
            IconButton(
              icon: const Icon(Icons.edit_note_outlined),
              tooltip: 'Enregistrer les présences',
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.teacherAttendanceTaking,
                arguments: _session,
              ),
            ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && rosterData == null,
        child: students.isEmpty && !provider.isLoading
            ? const EmptyState(message: 'Aucun étudiant dans ce groupe', icon: Icons.people_outline)
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: students.length,
                itemBuilder: (ctx, i) {
                  final student = students[i];
                  final studentId = student['id'] as int? ?? 0;
                  final attendance = attendanceMap[studentId];
                  final name = student['name'] ?? student['user']?['name'] ?? 'Étudiant';
                  final studentNum = student['student_number'] ?? student['matricule'];
                  final status = attendance?['status'];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppConstants.cardColor,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(color: AppConstants.primaryColor.withOpacity(0.05), blurRadius: 8),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: const TextStyle(
                              color: AppConstants.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              if (studentNum != null && studentNum.toString().isNotEmpty)
                                Text(
                                  studentNum.toString(),
                                  style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                                ),
                            ],
                          ),
                        ),
                        if (status != null)
                          StatusBadge(status: status)
                        else
                          const Text(
                            'Non enregistré',
                            style: TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
