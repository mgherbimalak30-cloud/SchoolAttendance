import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/complaint_model.dart';
import '../utils/date_formatter.dart';
import 'status_badge.dart';

class ComplaintCard extends StatelessWidget {
  final ComplaintModel complaint;
  final VoidCallback? onTap;

  const ComplaintCard({super.key, required this.complaint, this.onTap});

  @override
  Widget build(BuildContext context) {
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    complaint.subject,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppConstants.textPrimary,
                    ),
                  ),
                ),
                StatusBadge(status: complaint.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              complaint.description,
              style: const TextStyle(fontSize: 13, color: AppConstants.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 12, color: AppConstants.textSecondary),
                const SizedBox(width: 4),
                Text(
                  DateFormatter.formatDate(complaint.createdAt),
                  style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, color: AppConstants.textSecondary, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
