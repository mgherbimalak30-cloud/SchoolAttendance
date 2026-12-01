import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/teacher_provider.dart';
import '../../models/complaint_model.dart';
import '../../widgets/status_badge.dart';

class TeacherComplaintDetailScreen extends StatefulWidget {
  const TeacherComplaintDetailScreen({super.key});

  @override
  State<TeacherComplaintDetailScreen> createState() => _TeacherComplaintDetailScreenState();
}

class _TeacherComplaintDetailScreenState extends State<TeacherComplaintDetailScreen> {
  final _commentCtrl = TextEditingController();
  String? _selectedStatus;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(ComplaintModel complaint) async {
    final comment = _commentCtrl.text.trim();
    if (comment.isEmpty && _selectedStatus == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez un commentaire ou sélectionnez un statut')),
      );
      return;
    }
    if (comment.isNotEmpty && comment.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le commentaire doit comporter au moins 3 caractères')),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    final success = await context.read<TeacherProvider>().reviewComplaint(
      complaint.id,
      _commentCtrl.text.trim(),
      status: _selectedStatus,
    );
    setState(() => _isSubmitting = false);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Réclamation mise à jour'),
          backgroundColor: AppConstants.statusPresent,
        ),
      );
      // Recharger la liste avant de dépiler l'écran
      await context.read<TeacherProvider>().loadComplaints();
      if (!mounted) return;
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
    final complaint = ModalRoute.of(context)?.settings.arguments as ComplaintModel?;
    if (complaint == null) {
      return Scaffold(appBar: AppBar(title: const Text('Réclamation')), body: const Center(child: Text('Données introuvables')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Détail réclamation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Statut
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Réclamation #${complaint.id}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                StatusBadge(status: complaint.status, fontSize: 12),
              ],
            ),
            const SizedBox(height: 16),

            // Étudiant
            if (complaint.student != null) ...[
              _InfoTile(
                icon: Icons.person_outline,
                label: 'Étudiant',
                value: complaint.student?['name'] ?? '',
              ),
              const SizedBox(height: 10),
            ],

            // Objet
            _InfoTile(icon: Icons.subject_outlined, label: 'Objet', value: complaint.subject),
            const SizedBox(height: 10),

            // Description
            const Text('Description', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppConstants.textSecondary)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppConstants.dividerColor),
              ),
              child: Text(complaint.description, style: const TextStyle(fontSize: 14)),
            ),
            const SizedBox(height: 16),

            // Pièces jointes
            if (complaint.attachments.isNotEmpty) ...[
              const Text('Pièces jointes', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppConstants.textSecondary)),
              const SizedBox(height: 6),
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
                    const Icon(Icons.attach_file, size: 18, color: AppConstants.textSecondary),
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
              const SizedBox(height: 16),
            ],

            // Formulaire enseignant (uniquement si en attente)
            if (complaint.isPending) ...[
              const Divider(height: 24),
              const Text(
                'Votre réponse',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Statut optionnel (l'enseignant peut commenter seulement)
              const Text('Changer le statut (optionnel)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatusOption(
                      label: 'Accepter',
                      value: 'ACCEPTEE',
                      selected: _selectedStatus == 'ACCEPTEE',
                      color: AppConstants.statusPresent,
                      onTap: () => setState(() => _selectedStatus = _selectedStatus == 'ACCEPTEE' ? null : 'ACCEPTEE'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatusOption(
                      label: 'Rejeter',
                      value: 'REFUSEE',
                      selected: _selectedStatus == 'REFUSEE',
                      color: AppConstants.statusAbsent,
                      onTap: () => setState(() => _selectedStatus = _selectedStatus == 'REFUSEE' ? null : 'REFUSEE'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Commentaire
              const Text('Commentaire *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _commentCtrl,
                maxLines: 4,
                decoration: const InputDecoration(hintText: 'Votre commentaire sur cette réclamation...'),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : () => _submit(complaint),
                  icon: _isSubmitting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.send_outlined),
                  label: const Text('Envoyer ma réponse'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppConstants.accentColor),
                ),
              ),
            ] else ...[
              // Si déjà traité, afficher le commentaire existant
              if (complaint.teacherComment != null && complaint.teacherComment!.isNotEmpty) ...[
                const Divider(height: 24),
                const Text('Mon commentaire', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppConstants.textSecondary)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppConstants.accentColor.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(complaint.teacherComment!),
                ),
              ],
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppConstants.textSecondary),
        const SizedBox(width: 8),
        Text('$label : ', style: const TextStyle(fontSize: 13, color: AppConstants.textSecondary)),
        Expanded(
          child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class _StatusOption extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusOption({
    required this.label,
    required this.value,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
