class MovementModel {
  final int id;
  final int companyId;
  final int productId;
  final String? productName;
  final String? productReference;
  final int? sourceWarehouseId;
  final String? sourceWarehouseName;
  final int? destinationWarehouseId;
  final String? destinationWarehouseName;
  final int? userId;
  final String? userFullName;
  final String type;
  final int quantity;
  final int? previousQuantity;
  final int? newQuantity;
  final String? reason;
  final DateTime? createdAt;

  const MovementModel({
    required this.id,
    required this.companyId,
    required this.productId,
    this.productName,
    this.productReference,
    this.sourceWarehouseId,
    this.sourceWarehouseName,
    this.destinationWarehouseId,
    this.destinationWarehouseName,
    this.userId,
    this.userFullName,
    required this.type,
    required this.quantity,
    this.previousQuantity,
    this.newQuantity,
    this.reason,
    this.createdAt,
  });

  factory MovementModel.fromJson(Map<String, dynamic> json) {
    return MovementModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int,
      productId: json['productId'] as int,
      productName: json['productName'] as String?,
      productReference: json['productReference'] as String?,
      sourceWarehouseId: json['sourceWarehouseId'] as int?,
      sourceWarehouseName: json['sourceWarehouseName'] as String?,
      destinationWarehouseId: json['destinationWarehouseId'] as int?,
      destinationWarehouseName: json['destinationWarehouseName'] as String?,
      userId: json['userId'] as int?,
      userFullName: json['userFullName'] as String?,
      type: json['type'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      previousQuantity: json['previousQuantity'] as int?,
      newQuantity: json['newQuantity'] as int?,
      reason: json['reason'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
    );
  }
}
