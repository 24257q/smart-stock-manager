class StockModel {
  final int id;
  final int companyId;
  final int productId;
  final String? productName;
  final String? productReference;
  final String? barcode;
  final int warehouseId;
  final String? warehouseName;
  final int quantity;
  final int? minThreshold;
  final bool lowStock;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StockModel({
    required this.id,
    required this.companyId,
    required this.productId,
    this.productName,
    this.productReference,
    this.barcode,
    required this.warehouseId,
    this.warehouseName,
    required this.quantity,
    this.minThreshold,
    required this.lowStock,
    this.createdAt,
    this.updatedAt,
  });

  factory StockModel.fromJson(Map<String, dynamic> json) {
    return StockModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int,
      productId: json['productId'] as int,
      productName: json['productName'] as String?,
      productReference: json['productReference'] as String?,
      barcode: json['barcode'] as String?,
      warehouseId: json['warehouseId'] as int,
      warehouseName: json['warehouseName'] as String?,
      quantity: json['quantity'] as int? ?? 0,
      minThreshold: json['minThreshold'] as int?,
      lowStock: json['lowStock'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }
}
