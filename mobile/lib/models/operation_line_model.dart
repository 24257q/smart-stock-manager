class OperationLineModel {
  final int productId;
  final int quantity;

  const OperationLineModel({
    required this.productId,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'quantity': quantity,
      };
}

class StockOperationModel {
  final int id;
  final String type;
  final String? reason;
  final bool deliveryRequired;
  final String? clientName;
  final int? transportTaskId;

  const StockOperationModel({
    required this.id,
    required this.type,
    this.reason,
    this.deliveryRequired = false,
    this.clientName,
    this.transportTaskId,
  });

  factory StockOperationModel.fromJson(Map<String, dynamic> json) {
    return StockOperationModel(
      id: json['id'] as int,
      type: json['type'] as String? ?? '',
      reason: json['reason'] as String?,
      deliveryRequired: json['deliveryRequired'] as bool? ?? false,
      clientName: json['clientName'] as String?,
      transportTaskId: json['transportTaskId'] as int?,
    );
  }
}
