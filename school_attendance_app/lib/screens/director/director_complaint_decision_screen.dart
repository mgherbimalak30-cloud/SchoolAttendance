import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../utils/date_formatter.dart';
import '../../models/complaint_model.dart';
import '../../widgets/status_badge.dart';

class DirectorComplaintDecisionScreen extends StatefulWidget {
  const DirectorComplaintDecisionScreen({super.key});

  @override
  State<DirectorComplaintDecisionScreen> createState() => _DirectorComplaintDecisionScreenState();
}

class _DirectorComplaintDecisionScreenState extends State<DirectorComplaintDecisionScreen> {
  final _decisionCtrl = TextEditingController();
  String _selectedStatus = 'ACCEPTEE';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _decisionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(ComplaintModel complaint) async {
    if (_decisionCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez saisir le motif de votre décision')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final success = await context.read<DirectorProvider>().decideComplaint(
      complaint.id,
      _selectedStatus,
      _decisionCtrl.text.trim(),
    );
    setState(() => _isSubmitting = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_selectedStatus == 'ACCEPTEE' ? 'Réclamation acceptée' : 'Réclamation rejetée'),
          backgroundColor: _selectedStatus == 'ACCEPTEE' ? AppConstants.statusPresent : AppConstants.statusAbsent,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<DirectorProvider>().errorMessage ?? 'Erreur'),
          backgroundColor: AppConstants.statusAbsent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final complaint = ModalRoute.of(context)?.settings.arguments as ComplaintModel?;
    if (complaint == null) {
      return Scaffold(appBar: AppBar(title: const Text('Décision')), body: const Center(child: Text('Données introuvables')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Décision directeur')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info réclamation
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppConstants.cardColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: AppConstants.primaryColor.withOpacity(0.06), blurRadius: 8)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          complaint.subject,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      StatusBadge(status: complaint.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (complaint.student != null)
                    _InfoRow('Étudiant', complaint.student?['name'] ?? ''),
                  _InfoRow('Soumise le', DateFormatter.formatDate(complaint.createdAt)),
                  const SizedBox(height: 8),
                  const Text('Description', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppConstants.textSecondary)),
                  const SizedBox(height: 4),
                  Text(complaint.description, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),

            // Commentaire enseignant
            if (complaint.teacherComment != null && complaint.teacherComment!.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Commentaire enseignant', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppConstants.accentColor.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(complaint.teacherComment!, style: const TextStyle(fontSize: 13)),
              ),
            ],

            // Pièces jointes
            if (complaint.attachments.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Pièces jointes', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              ...complaint.attachments.map((att) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppConstants.dividerColor),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file, color: AppConstants.textSecondary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(att.originalFilename, style: const TextStyle(fontSize: 13))),
                    if (att.fileSize > 0)
                      Text(
                        '${(att.fileSize / 1024).toStringAsFixed(1)} Ko',
                        style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                      ),
                  ],
                ),
              )),
            ],

            if (complaint.isPending) ...[
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              const Text('Votre décision finale', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // Choix décision
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedStatus = 'ACCEPTEE'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _selectedStatus == 'ACCEPTEE'
                              ? AppConstants.statusPresent
                              : AppConstants.statusPresent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppConstants.statusPresent.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.check_circle_outline,
                              color: _selectedStatus == 'ACCEPTEE' ? Colors.white : AppConstants.statusPresent,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Accepter',
                              style: TextStyle(
                                color: _selectedStatus == 'ACCEPTEE' ? Colors.white : AppConstants.statusPresent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedStatus = 'REFUSEE'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _selectedStatus == 'REFUSEE'
                              ? AppConstants.statusAbsent
                              : AppConstants.statusAbsent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppConstants.statusAbsent.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.cancel_outlined,
                              color: _selectedStatus == 'REFUSEE' ? Colors.white : AppConstants.statusAbsent,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Rejeter',
                              style: TextStyle(
                                color: _selectedStatus == 'REFUSEE' ? Colors.white : AppConstants.statusAbsent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Motif
              const Text('Motif de la décision *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _decisionCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Expliquez le motif de votre décision...',
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : () => _submit(complaint),
                  icon: _isSubmitting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.gavel_outlined),
                  label: const Text('Rendre ma décision'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedStatus == 'ACCEPTEE'
                        ? AppConstants.statusPresent
                        : AppConstants.statusAbsent,
                  ),
                ),
              ),
            ] else ...[
              // Décision déjà rendue
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          complaint.isAccepted ? Icons.check_circle : Icons.cancel,
                          color: complaint.isAccepted ? AppConstants.statusPresent : AppConstants.statusAbsent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          complaint.isAccepted ? 'Réclamation acceptée' : 'Réclamation rejetée',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: complaint.isAccepted ? AppConstants.statusPresent : AppConstants.statusAbsent,
                          ),
                        ),
                      ],
                    ),
                    if (complaint.directorDecision != null) ...[
                      const SizedBox(height: 8),
                      Text(complaint.directorDecision!, style: const TextStyle(fontSize: 13)),
                    ],
                    if (complaint.resolvedAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Le ${DateFormatter.formatDate(complaint.resolvedAt)}',
                        style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text('$label : ', style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
