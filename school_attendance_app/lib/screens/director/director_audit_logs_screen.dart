import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../providers/director_provider.dart';
import '../../utils/date_formatter.dart';
import '../../models/audit_log_model.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/empty_state.dart';

class DirectorAuditLogsScreen extends StatefulWidget {
  const DirectorAuditLogsScreen({super.key});

  @override
  State<DirectorAuditLogsScreen> createState() => _DirectorAuditLogsScreenState();
}

class _DirectorAuditLogsScreenState extends State<DirectorAuditLogsScreen> {
  String? _selectedAction;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectorProvider>().loadAuditLogs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DirectorProvider>();
    final logs = provider.auditLogs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal d\'audit'),
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (action) {
              setState(() => _selectedAction = action);
              provider.loadAuditLogs(action: action);
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: null, child: Text('Tous')),
              const PopupMenuItem(value: 'CREATE', child: Text('Création')),
              const PopupMenuItem(value: 'UPDATE', child: Text('Modification')),
              const PopupMenuItem(value: 'DELETE', child: Text('Suppression')),
              const PopupMenuItem(value: 'LOGIN', child: Text('Connexion')),
            ],
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: provider.isLoading && logs.isEmpty,
        child: RefreshIndicator(
          onRefresh: () => provider.loadAuditLogs(action: _selectedAction),
          child: logs.isEmpty && !provider.isLoading
              ? const EmptyState(message: 'Aucun journal trouvé', icon: Icons.history_outlined)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  itemBuilder: (ctx, i) => _AuditLogTile(log: logs[i]),
                ),
        ),
      ),
    );
  }
}

class _AuditLogTile extends StatelessWidget {
  final AuditLogModel log;

  const _AuditLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final config = _actionConfig(log.action);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConstants.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: (config['color'] as Color).withOpacity(0.15)),
        boxShadow: [
          BoxShadow(color: AppConstants.primaryColor.withOpacity(0.04), blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (config['color'] as Color).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(config['icon'] as IconData, color: config['color'] as Color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      config['label'] as String,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: config['color'] as Color,
                      ),
                    ),
                    if (log.entityType != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '— ${log.entityType}',
                        style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Par : ${log.authorName}',
                  style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary),
                ),
                if (log.entityId != null)
                  Text('ID : ${log.entityId}', style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary)),
              ],
            ),
          ),
          Text(
            DateFormatter.formatShortDate(log.createdAt),
            style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _actionConfig(String action) {
    switch (action.toUpperCase()) {
      case 'CREATE':
        return {'label': 'Création', 'icon': Icons.add_circle_outline, 'color': AppConstants.statusPresent};
      case 'UPDATE':
        return {'label': 'Modification', 'icon': Icons.edit_outlined, 'color': AppConstants.primaryColor};
      case 'DELETE':
        return {'label': 'Suppression', 'icon': Icons.delete_outline, 'color': AppConstants.statusAbsent};
      case 'LOGIN':
        return {'label': 'Connexion', 'icon': Icons.login_outlined, 'color': AppConstants.accentColor};
      case 'LOGOUT':
        return {'label': 'Déconnexion', 'icon': Icons.logout_outlined, 'color': AppConstants.textSecondary};
      default:
        return {'label': action, 'icon': Icons.history, 'color': AppConstants.textSecondary};
    }
  }
}
