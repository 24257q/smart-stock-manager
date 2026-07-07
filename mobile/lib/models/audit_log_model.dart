class AuditLogModel {
  final int id;
  final int? companyId;
  final String? companyName;
  final int? userId;
  final String userEmail;
  final String? userFullName;
  final String action;
  final String entityType;
  final int? entityId;
  final String description;
  final String? metadataJson;
  final DateTime? createdAt;

  AuditLogModel({
    required this.id,
    this.companyId,
    this.companyName,
    this.userId,
    required this.userEmail,
    this.userFullName,
    required this.action,
    required this.entityType,
    this.entityId,
    required this.description,
    this.metadataJson,
    this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int?,
      companyName: json['companyName'] as String?,
      userId: json['userId'] as int?,
      userEmail: json['userEmail'] as String? ?? 'system',
      userFullName: json['userFullName'] as String?,
      action: json['action'] as String,
      entityType: json['entityType'] as String,
      entityId: json['entityId'] as int?,
      description: json['description'] as String,
      metadataJson: json['metadataJson'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}
