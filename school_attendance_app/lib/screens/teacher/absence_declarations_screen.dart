import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/teacher_provider.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../models/attendance_model.dart';

class AbsenceDeclarationsScreen extends StatefulWidget {
  const AbsenceDeclarationsScreen({super.key});

  @override
  State<AbsenceDeclarationsScreen> createState() => _AbsenceDeclarationsScreenState();
}

class _AbsenceDeclarationsScreenState extends State<AbsenceDeclarationsScreen> {
  bool? _filterConfirmed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TeacherProvider>().loadAbsenceDeclarations();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final declarations = provider.declarations;

    return Scaffold(
      appBar: AppBar(title: const Text('Déclarations d\'absence')),
      body: LoadingOverlay(
        isLoading: provider.isLoading && declarations.isEmpty,
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _buildChip('Toutes', null),
                  _buildChip('En attente', false),
                  _buildChip('Confirmées', true),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadAbsenceDeclarations(teacherConfirmed: _filterConfirmed),
                child: declarations.isEmpty && !provider.isLoading
                    ? const EmptyState(
                        message: 'Aucune déclaration trouvée',
                        icon: Icons.notifications_outlined,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: declarations.length,
                        itemBuilder: (ctx, i) => _DeclarationTile(
                          record: declarations[i],
                          onReview: () => _showReviewDialog(declarations[i]),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label, bool? confirmed) {
    final selected = _filterConfirmed == confirmed;
    return GestureDetector(
      onTap: () {
        setState(() => _filterConfirmed = confirmed);
        context.read<TeacherProvider>().loadAbsenceDeclarations(teacherConfirmed: confirmed);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppConstants.accentColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppConstants.accentColor : AppConstants.dividerColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppConstants.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  void _showReviewDialog(AttendanceModel record) {
    final commentCtrl = TextEditingController();
    bool confirmed = true;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Réviser la déclaration'),
        content: StatefulBuilder(
          builder: (ctx, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Motif étudiant : ${record.studentReason ?? 'Non spécifié'}',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              const Text('Votre décision :', style: TextStyle(fontWeight: FontWeight.w600)),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<bool>(
                      title: const Text('Confirmer', style: TextStyle(fontSize: 13)),
                      value: true,
                      groupValue: confirmed,
                      onChanged: (v) => setDialogState(() => confirmed = v!),
                      dense: true,
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<bool>(
                      title: const Text('Refuser', style: TextStyle(fontSize: 13)),
                      value: false,
                      groupValue: confirmed,
                      onChanged: (v) => setDialogState(() => confirmed = v!),
                      dense: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Commentaire (optionnel)...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await context.read<TeacherProvider>().reviewAbsenceDeclaration(
                record.id,
                teacherConfirmed: confirmed,
                comment: commentCtrl.text.trim().isEmpty ? null : commentCtrl.text.trim(),
              );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? (confirmed ? 'Déclaration confirmée ✓' : 'Déclaration refusée')
                        : context.read<TeacherProvider>().errorMessage ?? 'Erreur lors de la révision',
                  ),
                  backgroundColor: success
                      ? (confirmed ? AppConstants.statusPresent : AppConstants.statusAbsent)
                      : AppConstants.statusAbsent,
                ),
              );
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }
}

class _DeclarationTile extends StatelessWidget {
  final AttendanceModel record;
  final VoidCallback onReview;

  const _DeclarationTile({required this.record, required this.onReview});

  @override
  Widget build(BuildContext context) {
    final studentName = record.student?['name'] ?? 'Étudiant';
    final subject = record.session?.subject?.name ?? 'Séance';
    final date = record.session?.date ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: record.teacherConfirmed
              ? AppConstants.statusPresent.withOpacity(0.3)
              : AppConstants.statusPending.withOpacity(0.3),
        ),
        boxShadow: [
          BoxShadow(color: AppConstants.primaryColor.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  studentName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: record.teacherConfirmed
                      ? AppConstants.statusPresent.withOpacity(0.1)
                      : AppConstants.statusPending.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.teacherConfirmed ? 'Confirmée' : 'En attente',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: record.teacherConfirmed ? AppConstants.statusPresent : AppConstants.statusPending,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('$subject — $date', style: const TextStyle(fontSize: 13, color: AppConstants.textSecondary)),
          if (record.studentReason != null) ...[
            const SizedBox(height: 4),
            Text(
              'Motif : ${record.studentReason}',
              style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (!record.teacherConfirmed) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: onReview,
                icon: const Icon(Icons.rate_review_outlined, size: 16),
                label: const Text('Réviser', style: TextStyle(fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  minimumSize: const Size(100, 36),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
