class NotificationModel {
  final int id;
  final int companyId;
  final int? userId;
  final String type;
  final String title;
  final String message;
  final String? entityType;
  final int? entityId;
  final bool read;
  final DateTime? createdAt;

  NotificationModel({
    required this.id,
    required this.companyId,
    this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.entityType,
    this.entityId,
    required this.read,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int,
      userId: json['userId'] as int?,
      type: json['type'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      entityType: json['entityType'] as String?,
      entityId: json['entityId'] as int?,
      read: json['read'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}
