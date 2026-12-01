import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/student_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import '../../utils/date_formatter.dart';
import '../../models/attendance_model.dart';

class StudentAttendancesScreen extends StatefulWidget {
  const StudentAttendancesScreen({super.key});

  @override
  State<StudentAttendancesScreen> createState() => _StudentAttendancesScreenState();
}

class _StudentAttendancesScreenState extends State<StudentAttendancesScreen> {
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadAttendances();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final records = provider.attendances;
    final summary = provider.attendanceSummary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes présences'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Faire une réclamation',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.studentSubmitComplaint),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && records.isEmpty,
        child: Column(
          children: [
            // Résumé
            if (summary.isNotEmpty) _buildSummary(summary),
            // Filtres
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildChip('Tous', null),
                  _buildChip('Présent', 'PRESENT'),
                  _buildChip('Absent', 'ABSENT'),
                  _buildChip('Retard', 'RETARD'),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadAttendances(status: _selectedStatus),
                child: records.isEmpty && !provider.isLoading
                    ? const EmptyState(
                        message: 'Aucun enregistrement trouvé',
                        icon: Icons.check_circle_outline,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: records.length,
                        itemBuilder: (ctx, i) => _AttendanceTile(
                          record: records[i],
                          onComplain: () => Navigator.of(context).pushNamed(
                            AppRoutes.studentSubmitComplaint,
                            arguments: records[i],
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(Map<String, dynamic> summary) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppConstants.primaryColor.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SummaryItem(label: 'Présent', value: '${summary['presents'] ?? 0}', color: AppConstants.statusPresent),
          _SummaryItem(label: 'Absent', value: '${summary['absences'] ?? 0}', color: AppConstants.statusAbsent),
          _SummaryItem(label: 'Retard', value: '${summary['lates'] ?? 0}', color: AppConstants.statusLate),
          _SummaryItem(
            label: 'Assiduité',
            value: '${double.tryParse(summary['attendance_rate']?.toString() ?? '0')?.toStringAsFixed(0) ?? 0}%',
            color: AppConstants.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, String? status) {
    final selected = _selectedStatus == status;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedStatus = status);
        context.read<StudentProvider>().loadAttendances(status: status);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppConstants.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppConstants.primaryColor : AppConstants.dividerColor),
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
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryItem({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary)),
      ],
    );
  }
}

class _AttendanceTile extends StatelessWidget {
  final AttendanceModel record;
  final VoidCallback? onComplain;

  const _AttendanceTile({required this.record, this.onComplain});

  @override
  Widget build(BuildContext context) {
    final session = record.session;
    final subjectName = session?.subject?.name ?? 'Séance';
    final date = session?.date ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: AppConstants.primaryColor.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _statusColor(record.status).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_statusIcon(record.status), color: _statusColor(record.status), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subjectName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  DateFormatter.formatDate(date),
                  style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                ),
                if (record.declaredByStudent)
                  const Text('Déclarée par l\'étudiant', style: TextStyle(fontSize: 11, color: AppConstants.statusPending)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(status: record.status),
              if (record.isAbsent && !record.hasComplaint && onComplain != null) ...[
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: onComplain,
                  child: const Text(
                    'Réclamer',
                    style: TextStyle(fontSize: 11, color: AppConstants.accentColor, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'PRESENT': return AppConstants.statusPresent;
      case 'ABSENT': return AppConstants.statusAbsent;
      case 'RETARD': return AppConstants.statusLate;
      default: return AppConstants.textSecondary;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'PRESENT': return Icons.check_circle_outline;
      case 'ABSENT': return Icons.cancel_outlined;
      case 'RETARD': return Icons.schedule_outlined;
      default: return Icons.help_outline;
    }
  }
}
