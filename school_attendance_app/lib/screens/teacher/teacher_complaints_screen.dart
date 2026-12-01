import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/teacher_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/complaint_card.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class TeacherComplaintsScreen extends StatefulWidget {
  const TeacherComplaintsScreen({super.key});

  @override
  State<TeacherComplaintsScreen> createState() => _TeacherComplaintsScreenState();
}

class _TeacherComplaintsScreenState extends State<TeacherComplaintsScreen> {
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TeacherProvider>().loadComplaints();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final complaints = provider.complaints;

    return Scaffold(
      appBar: AppBar(title: const Text('Réclamations')),
      body: LoadingOverlay(
        isLoading: provider.isLoading && complaints.isEmpty,
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _buildChip('Toutes', null),
                  _buildChip('En attente', 'EN_ATTENTE'),
                  _buildChip('Acceptées', 'ACCEPTEE'),
                  _buildChip('Refusées', 'REFUSEE'),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadComplaints(status: _selectedStatus),
                child: complaints.isEmpty && !provider.isLoading
                    ? const EmptyState(message: 'Aucune réclamation', icon: Icons.message_outlined)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: complaints.length,
                        itemBuilder: (ctx, i) => ComplaintCard(
                          complaint: complaints[i],
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.teacherComplaintDetail,
                            arguments: complaints[i],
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

  Widget _buildChip(String label, String? status) {
    final selected = _selectedStatus == status;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedStatus = status);
        context.read<TeacherProvider>().loadComplaints(status: status);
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
}
