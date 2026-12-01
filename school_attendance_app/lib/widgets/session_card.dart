import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/date_formatter.dart';
import '../models/session_model.dart';
import 'status_badge.dart';

class SessionCard extends StatelessWidget {
  final SessionModel session;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SessionCard({
    super.key,
    required this.session,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = session.date;
    final subjectName = session.subject?.name ?? 'Matière';
    final className = session.schoolClass?.name;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppConstants.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppConstants.primaryColor.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Date block
            Container(
              width: 52,
              height: 60,
              decoration: BoxDecoration(
                color: AppConstants.primaryColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _dayOfDate(dateStr),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.primaryColor,
                    ),
                  ),
                  Text(
                    _monthOfDate(dateStr),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppConstants.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppConstants.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 13, color: AppConstants.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${DateFormatter.formatTime(session.startTime)} → ${DateFormatter.formatTime(session.endTime)}',
                        style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                      ),
                    ],
                  ),
                  if (className != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.school_outlined, size: 13, color: AppConstants.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          className,
                          style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                        ),
                      ],
                    ),
                  ],
                  if (session.room.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.room_outlined, size: 13, color: AppConstants.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          session.room,
                          style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge(status: session.status),
                if (trailing != null) ...[
                  const SizedBox(height: 8),
                  trailing!,
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _dayOfDate(String dateStr) {
    try {
      return DateTime.parse(dateStr).day.toString();
    } catch (_) {
      return '--';
    }
  }

  String _monthOfDate(String dateStr) {
    const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];
    try {
      final m = DateTime.parse(dateStr).month;
      return months[m - 1];
    } catch (_) {
      return '---';
    }
  }
}
