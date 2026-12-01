import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../utils/date_formatter.dart';
import '../../models/complaint_model.dart';
import '../../widgets/status_badge.dart';

class StudentComplaintDetailScreen extends StatelessWidget {
  const StudentComplaintDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final complaint = ModalRoute.of(context)?.settings.arguments as ComplaintModel?;

    if (complaint == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Réclamation')),
        body: const Center(child: Text('Données introuvables')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Détail réclamation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Statut en haut
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Réclamation #${complaint.id}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                StatusBadge(status: complaint.status, fontSize: 12),
              ],
            ),
            const SizedBox(height: 20),

            // Objet
            _Section(
              title: 'Objet',
              child: Text(complaint.subject, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),

            // Description
            _Section(
              title: 'Description',
              child: Text(complaint.description, style: const TextStyle(fontSize: 14, color: AppConstants.textSecondary)),
            ),

            // Séance concernée
            if (complaint.attendanceRecord != null) ...[
              _Section(
                title: 'Absence concernée',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoRow(label: 'Statut enregistré', value: complaint.attendanceRecord?['status'] ?? ''),
                    _InfoRow(
                      label: 'Date de soumission',
                      value: DateFormatter.formatDate(complaint.createdAt),
                    ),
                  ],
                ),
              ),
            ],

            // Commentaire enseignant
            if (complaint.teacherComment != null && complaint.teacherComment!.isNotEmpty) ...[
              _Section(
                title: 'Commentaire enseignant',
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(complaint.teacherComment!, style: const TextStyle(fontSize: 14)),
                ),
              ),
            ],

            // Décision directeur
            if (complaint.directorDecision != null && complaint.directorDecision!.isNotEmpty) ...[
              _Section(
                title: 'Décision du directeur',
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: complaint.isAccepted
                        ? AppConstants.statusPresent.withOpacity(0.08)
                        : AppConstants.statusAbsent.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: complaint.isAccepted
                          ? AppConstants.statusPresent.withOpacity(0.3)
                          : AppConstants.statusAbsent.withOpacity(0.3),
                    ),
                  ),
                  child: Text(complaint.directorDecision!, style: const TextStyle(fontSize: 14)),
                ),
              ),
            ],

            // Pièces jointes
            if (complaint.attachments.isNotEmpty) ...[
              _Section(
                title: 'Pièces jointes',
                child: Column(
                  children: complaint.attachments.map((att) => _AttachmentTile(attachment: att)).toList(),
                ),
              ),
            ],

            // Dates
            const Divider(height: 32),
            _InfoRow(label: 'Soumise le', value: DateFormatter.formatDate(complaint.createdAt)),
            if (complaint.resolvedAt != null)
              _InfoRow(label: 'Résolue le', value: DateFormatter.formatDate(complaint.resolvedAt)),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppConstants.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text('$label : ', style: const TextStyle(fontSize: 13, color: AppConstants.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  final ComplaintAttachmentModel attachment;

  const _AttachmentTile({required this.attachment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppConstants.dividerColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.attach_file, color: AppConstants.textSecondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              attachment.originalFilename,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Text(
            '${(attachment.fileSize / 1024).toStringAsFixed(1)} Ko',
            style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
          ),
        ],
      ),
    );
  }
}
