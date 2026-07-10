import '../core/l10n/app_localizations.dart';

enum InboxCategory {
  alert,
  stockMovement,
  system,
  redistribution;

  static InboxCategory? fromApi(String? value) {
    switch (value) {
      case 'ALERT':
        return InboxCategory.alert;
      case 'STOCK_MOVEMENT':
        return InboxCategory.stockMovement;
      case 'SYSTEM':
        return InboxCategory.system;
      case 'REDISTRIBUTION':
        return InboxCategory.redistribution;
      default:
        return null;
    }
  }

  String get apiValue {
    switch (this) {
      case InboxCategory.alert:
        return 'ALERT';
      case InboxCategory.stockMovement:
        return 'STOCK_MOVEMENT';
      case InboxCategory.system:
        return 'SYSTEM';
      case InboxCategory.redistribution:
        return 'REDISTRIBUTION';
    }
  }

  String get label {
    switch (this) {
      case InboxCategory.alert:
        return 'Alertes stock';
      case InboxCategory.stockMovement:
        return 'Mouvements';
      case InboxCategory.system:
        return 'Système';
      case InboxCategory.redistribution:
        return 'Redistribution';
    }
  }

  String localizedLabel(AppLocalizations l10n) {
    switch (this) {
      case InboxCategory.alert:
        return l10n.inboxCategoryAlerts;
      case InboxCategory.stockMovement:
        return l10n.inboxCategoryMovements;
      case InboxCategory.system:
        return l10n.inboxCategorySystem;
      case InboxCategory.redistribution:
        return l10n.inboxCategoryRedistribution;
    }
  }
}

enum InboxPriority {
  critical,
  high,
  normal,
  low;

  static InboxPriority fromApi(String? value) {
    switch (value) {
      case 'CRITICAL':
        return InboxPriority.critical;
      case 'HIGH':
        return InboxPriority.high;
      case 'LOW':
        return InboxPriority.low;
      default:
        return InboxPriority.normal;
    }
  }
}

class InboxItemModel {
  final String sourceType;
  final int sourceId;
  final InboxCategory category;
  final InboxPriority priority;
  final String type;
  final String title;
  final String message;
  final int? productId;
  final String? productName;
  final int? warehouseId;
  final String? warehouseName;
  final bool read;
  final DateTime? createdAt;

  InboxItemModel({
    required this.sourceType,
    required this.sourceId,
    required this.category,
    required this.priority,
    required this.type,
    required this.title,
    required this.message,
    this.productId,
    this.productName,
    this.warehouseId,
    this.warehouseName,
    required this.read,
    this.createdAt,
  });

  factory InboxItemModel.fromJson(Map<String, dynamic> json) {
    return InboxItemModel(
      sourceType: json['sourceType'] as String,
      sourceId: json['sourceId'] as int,
      category: InboxCategory.fromApi(json['category'] as String?) ?? InboxCategory.system,
      priority: InboxPriority.fromApi(json['priority'] as String?),
      type: json['type'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      productId: json['productId'] as int?,
      productName: json['productName'] as String?,
      warehouseId: json['warehouseId'] as int?,
      warehouseName: json['warehouseName'] as String?,
      read: json['read'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}
