enum TransportTaskType {
  warehouseTransfer,
  clientDelivery;

  static TransportTaskType fromApi(String? value) {
    switch (value) {
      case 'CLIENT_DELIVERY':
        return TransportTaskType.clientDelivery;
      case 'WAREHOUSE_TRANSFER':
      default:
        return TransportTaskType.warehouseTransfer;
    }
  }

  String get label {
    switch (this) {
      case TransportTaskType.warehouseTransfer:
        return 'Transfert entrepôt';
      case TransportTaskType.clientDelivery:
        return 'Livraison client';
    }
  }
}

class TransportTaskItemModel {
  final int id;
  final int productId;
  final String productName;
  final String? productReference;
  final int quantity;

  const TransportTaskItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    this.productReference,
    required this.quantity,
  });

  factory TransportTaskItemModel.fromJson(Map<String, dynamic> json) {
    return TransportTaskItemModel(
      id: json['id'] as int? ?? 0,
      productId: json['productId'] as int,
      productName: json['productName'] as String? ?? '',
      productReference: json['productReference'] as String?,
      quantity: json['quantity'] as int? ?? 0,
    );
  }
}

enum TransportStatus {
  available,
  inProgress,
  completed,
  cancelled;

  static TransportStatus? fromApi(String? value) {
    switch (value) {
      case 'AVAILABLE':
        return TransportStatus.available;
      case 'IN_PROGRESS':
        return TransportStatus.inProgress;
      case 'COMPLETED':
        return TransportStatus.completed;
      case 'CANCELLED':
        return TransportStatus.cancelled;
      default:
        return null;
    }
  }

  String get apiValue {
    switch (this) {
      case TransportStatus.available:
        return 'AVAILABLE';
      case TransportStatus.inProgress:
        return 'IN_PROGRESS';
      case TransportStatus.completed:
        return 'COMPLETED';
      case TransportStatus.cancelled:
        return 'CANCELLED';
    }
  }

  String get label {
    switch (this) {
      case TransportStatus.available:
        return 'Disponible';
      case TransportStatus.inProgress:
        return 'En cours';
      case TransportStatus.completed:
        return 'Terminé';
      case TransportStatus.cancelled:
        return 'Annulé';
    }
  }

  String transferStatusLabel(TransportTaskType type) {
    switch (this) {
      case TransportStatus.available:
        return 'Créé';
      case TransportStatus.inProgress:
        return type == TransportTaskType.clientDelivery
            ? 'En livraison'
            : 'En cours';
      case TransportStatus.completed:
        return type == TransportTaskType.clientDelivery ? 'Livré' : 'Terminé';
      case TransportStatus.cancelled:
        return 'Annulé';
    }
  }
}

class TransportTaskModel {
  final int id;
  final int companyId;
  final int? operationId;
  final TransportTaskType taskType;
  final int productId;
  final String productName;
  final String? productReference;
  final int sourceWarehouseId;
  final String sourceWarehouseName;
  final double? sourceLatitude;
  final double? sourceLongitude;
  final int? destinationWarehouseId;
  final String destinationWarehouseName;
  final double? destinationLatitude;
  final double? destinationLongitude;
  final String? clientName;
  final String? deliveryMapsUrl;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final int quantity;
  final String? reason;
  final TransportStatus status;
  final int? createdByUserId;
  final String? createdByName;
  final int? assignedUserId;
  final String? assignedUserName;
  final int? stockMovementId;
  final List<TransportTaskItemModel> items;
  final DateTime? assignedAt;
  final DateTime? completedAt;
  final String? cancellationReason;
  final DateTime? cancelledAt;
  final String? cancelledByName;
  final DateTime? createdAt;

  const TransportTaskModel({
    required this.id,
    required this.companyId,
    this.operationId,
    required this.taskType,
    required this.productId,
    required this.productName,
    this.productReference,
    required this.sourceWarehouseId,
    required this.sourceWarehouseName,
    this.sourceLatitude,
    this.sourceLongitude,
    this.destinationWarehouseId,
    required this.destinationWarehouseName,
    this.destinationLatitude,
    this.destinationLongitude,
    this.clientName,
    this.deliveryMapsUrl,
    this.deliveryLatitude,
    this.deliveryLongitude,
    required this.quantity,
    this.reason,
    required this.status,
    this.createdByUserId,
    this.createdByName,
    this.assignedUserId,
    this.assignedUserName,
    this.stockMovementId,
    this.items = const [],
    this.assignedAt,
    this.completedAt,
    this.cancellationReason,
    this.cancelledAt,
    this.cancelledByName,
    this.createdAt,
  });

  factory TransportTaskModel.fromJson(Map<String, dynamic> json) {
    return TransportTaskModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int,
      operationId: json['operationId'] as int?,
      taskType: TransportTaskType.fromApi(json['taskType'] as String?),
      productId: json['productId'] as int,
      productName: json['productName'] as String? ?? '',
      productReference: json['productReference'] as String?,
      sourceWarehouseId: json['sourceWarehouseId'] as int,
      sourceWarehouseName: json['sourceWarehouseName'] as String? ?? '',
      sourceLatitude: (json['sourceLatitude'] as num?)?.toDouble(),
      sourceLongitude: (json['sourceLongitude'] as num?)?.toDouble(),
      destinationWarehouseId: json['destinationWarehouseId'] as int?,
      destinationWarehouseName: json['destinationWarehouseName'] as String? ?? '',
      destinationLatitude: (json['destinationLatitude'] as num?)?.toDouble(),
      destinationLongitude: (json['destinationLongitude'] as num?)?.toDouble(),
      clientName: json['clientName'] as String?,
      deliveryMapsUrl: json['deliveryMapsUrl'] as String?,
      deliveryLatitude: (json['deliveryLatitude'] as num?)?.toDouble(),
      deliveryLongitude: (json['deliveryLongitude'] as num?)?.toDouble(),
      quantity: json['quantity'] as int? ?? 0,
      reason: json['reason'] as String?,
      status: TransportStatus.fromApi(json['status'] as String?) ??
          TransportStatus.available,
      createdByUserId: json['createdByUserId'] as int?,
      createdByName: json['createdByName'] as String?,
      assignedUserId: json['assignedUserId'] as int?,
      assignedUserName: json['assignedUserName'] as String?,
      stockMovementId: json['stockMovementId'] as int?,
      items: (json['items'] as List? ?? [])
          .map((e) => TransportTaskItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      assignedAt: json['assignedAt'] != null
          ? DateTime.tryParse(json['assignedAt'] as String)
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      cancellationReason: json['cancellationReason'] as String?,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'] as String)
          : null,
      cancelledByName: json['cancelledByName'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  String get displayTitle {
    if (taskType == TransportTaskType.clientDelivery) {
      return 'Livraison #$id';
    }
    return 'Transfert #$id';
  }

  int get productCount => items.isNotEmpty ? items.length : 1;

  String get statusLabel => status.transferStatusLabel(taskType);
}
