import 'package:flutter/material.dart';
import '../utils/constants.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final double fontSize;

  const StatusBadge({super.key, required this.status, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    final config = _getConfig(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config['color'].withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        config['label'],
        style: TextStyle(
          color: config['color'],
          fontWeight: FontWeight.w600,
          fontSize: fontSize,
        ),
      ),
    );
  }

  Map<String, dynamic> _getConfig(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT':
        return {'label': 'Présent', 'color': AppConstants.statusPresent};
      case 'ABSENT':
        return {'label': 'Absent', 'color': AppConstants.statusAbsent};
      case 'RETARD':
        return {'label': 'Retard', 'color': AppConstants.statusLate};
      case 'EN_ATTENTE':
        return {'label': 'En attente', 'color': AppConstants.statusPending};
      case 'ACCEPTEE':
        return {'label': 'Acceptée', 'color': AppConstants.statusPresent};
      case 'REFUSEE':
        return {'label': 'Refusée', 'color': AppConstants.statusAbsent};
      case 'PLANIFIEE':
        return {'label': 'Planifiée', 'color': AppConstants.sessionPlanned};
      case 'TERMINEE':
        return {'label': 'Terminée', 'color': AppConstants.sessionCompleted};
      case 'ANNULEE':
        return {'label': 'Annulée', 'color': AppConstants.sessionCancelled};
      default:
        return {'label': status, 'color': AppConstants.textSecondary};
    }
  }
}
