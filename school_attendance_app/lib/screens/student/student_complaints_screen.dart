import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/student_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/complaint_card.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class StudentComplaintsScreen extends StatefulWidget {
  const StudentComplaintsScreen({super.key});

  @override
  State<StudentComplaintsScreen> createState() => _StudentComplaintsScreenState();
}

class _StudentComplaintsScreenState extends State<StudentComplaintsScreen> {
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadComplaints();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final complaints = provider.complaints;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes réclamations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Nouvelle réclamation',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.studentSubmitComplaint),
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && complaints.isEmpty,
        child: Column(
          children: [
            // Filtres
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
                    ? EmptyState(
                        message: 'Aucune réclamation',
                        subMessage: 'Soumettez une réclamation si vous contestez une absence enregistrée.',
                        icon: Icons.message_outlined,
                        onAction: () => Navigator.of(context).pushNamed(AppRoutes.studentSubmitComplaint),
                        actionLabel: 'Nouvelle réclamation',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: complaints.length,
                        itemBuilder: (ctx, i) => ComplaintCard(
                          complaint: complaints[i],
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.studentComplaintDetail,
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
        context.read<StudentProvider>().loadComplaints(status: status);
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
