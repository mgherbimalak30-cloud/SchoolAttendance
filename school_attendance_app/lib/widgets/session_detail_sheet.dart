import 'package:flutter/material.dart';
import '../models/session_model.dart';
import '../utils/constants.dart';
import '../utils/date_formatter.dart';
import '../routes/app_routes.dart';
import 'status_badge.dart';

class SessionDetailSheet extends StatelessWidget {
  final SessionModel session;
  final bool isStudent;
  final bool isTeacher;
  final VoidCallback? onActionCompleted;

  const SessionDetailSheet({
    super.key,
    required this.session,
    this.isStudent = false,
    this.isTeacher = false,
    this.onActionCompleted,
  });

  static void show(
    BuildContext context, {
    required SessionModel session,
    bool isStudent = false,
    bool isTeacher = false,
    VoidCallback? onActionCompleted,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SessionDetailSheet(
        session: session,
        isStudent: isStudent,
        isTeacher: isTeacher,
        onActionCompleted: onActionCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subject = session.subject;
    final schoolClass = session.schoolClass;
    final subjectName = subject?.name ?? 'Matière non spécifiée';
    final subjectCode = subject?.code;
    final teacherName = session.teacherName;
    final specialty = session.teacher?['specialty'];
    final className = schoolClass?.name ?? 'Classe non assignée';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poignée de glissement
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // En-tête : Titre matière & Statut
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subjectCode != null && subjectCode.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          subjectCode,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppConstants.primaryColor,
                          ),
                        ),
                      ),
                    Text(
                      subjectName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StatusBadge(status: session.status),
            ],
          ),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Grille des détails
          _buildInfoRow(
            icon: Icons.calendar_today_outlined,
            title: 'Date',
            value: DateFormatter.formatFullDate(session.date),
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.access_time_outlined,
            title: 'Horaires',
            value: '${DateFormatter.formatTime(session.startTime)} → ${DateFormatter.formatTime(session.endTime)}',
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.room_outlined,
            title: 'Salle',
            value: session.room.isNotEmpty ? session.room : 'Non assignée',
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.groups_outlined,
            title: 'Classe',
            value: className,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.person_outline,
            title: isTeacher ? 'Rôle' : 'Enseignant',
            value: isTeacher ? 'Responsable du cours' : teacherName,
            subtitle: !isTeacher && specialty != null ? specialty.toString() : null,
          ),

          const SizedBox(height: 24),

          // Actions contextuelles selon le rôle
          if (isStudent) ...[
            if (session.isPlanned)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushNamed(
                      AppRoutes.studentDeclareAbsence,
                      arguments: session,
                    ).then((_) => onActionCompleted?.call());
                  },
                  icon: const Icon(Icons.event_busy_outlined),
                  label: const Text('Déclarer une absence pour ce cours'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.statusAbsent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  session.isCompleted
                      ? 'Cette séance est déjà terminée. En cas de contestation, déposez une réclamation dans la section Présences.'
                      : 'Cette séance a été annulée.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                ),
              ),
          ],

          if (isTeacher) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(
                        AppRoutes.teacherRoster,
                        arguments: session,
                      );
                    },
                    icon: const Icon(Icons.people_outline, size: 18),
                    label: const Text('Feuille d\'appel', style: TextStyle(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                if (session.isPlanned) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).pushNamed(
                          AppRoutes.teacherAttendanceTaking,
                          arguments: session,
                        ).then((_) => onActionCompleted?.call());
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Faire l\'appel', style: TextStyle(fontSize: 13)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.accentColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
    String? subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppConstants.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppConstants.textPrimary),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
