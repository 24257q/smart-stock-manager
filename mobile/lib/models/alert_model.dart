enum AlertType {
  lowStock,
  outOfStock,
  system;

  static AlertType fromJson(String? value) {
    switch (value) {
      case 'LOW_STOCK':
        return AlertType.lowStock;
      case 'OUT_OF_STOCK':
        return AlertType.outOfStock;
      case 'SYSTEM':
        return AlertType.system;
      default:
        return AlertType.system;
    }
  }

  String toJson() {
    switch (this) {
      case AlertType.lowStock:
        return 'LOW_STOCK';
      case AlertType.outOfStock:
        return 'OUT_OF_STOCK';
      case AlertType.system:
        return 'SYSTEM';
    }
  }
}

class AlertModel {
  final int id;
  final int companyId;
  final int productId;
  final String? productName;
  final int warehouseId;
  final String? warehouseName;
  final AlertType type;
  final String message;
  final bool read;
  final DateTime? createdAt;

  const AlertModel({
    required this.id,
    required this.companyId,
    required this.productId,
    this.productName,
    required this.warehouseId,
    this.warehouseName,
    required this.type,
    required this.message,
    required this.read,
    this.createdAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id'] as int? ?? 0,
      companyId: json['companyId'] as int? ?? 0,
      productId: json['productId'] as int? ?? 0,
      productName: json['productName'] as String?,
      warehouseId: json['warehouseId'] as int? ?? 0,
      warehouseName: json['warehouseName'] as String?,
      type: AlertType.fromJson(json['type'] as String?),
      message: json['message'] as String? ?? '',
      read: json['read'] as bool? ?? json['isRead'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'productId': productId,
      'productName': productName,
      'warehouseId': warehouseId,
      'warehouseName': warehouseName,
      'type': type.toJson(),
      'message': message,
      'read': read,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
