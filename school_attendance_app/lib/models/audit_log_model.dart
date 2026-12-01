class AuditLogModel {
  final int id;
  final String action;
  final String? entityType;
  final int? entityId;
  final Map<String, dynamic>? user;
  final dynamic oldValues;
  final dynamic newValues;
  final String? ipAddress;
  final String? createdAt;

  AuditLogModel({
    required this.id,
    required this.action,
    this.entityType,
    this.entityId,
    this.user,
    this.oldValues,
    this.newValues,
    this.ipAddress,
    this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: json['id'] ?? 0,
      action: json['action'] ?? '',
      entityType: json['entity_type'],
      entityId: json['entity_id'],
      user: json['user'],
      oldValues: json['old_values'],
      newValues: json['new_values'],
      ipAddress: json['ip_address'],
      createdAt: json['created_at'],
    );
  }

  String get authorName => user?['name'] ?? 'Système';
}
