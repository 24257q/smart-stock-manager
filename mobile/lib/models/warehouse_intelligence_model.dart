class WarehouseMetricsModel {
  final int warehouseId;
  final String warehouseName;
  final String? location;
  final int totalProducts;
  final int totalUnits;
  final double totalStockValue;
  final int lowStockCount;
  final int understockCount;
  final int overstockCount;
  final int outOfStockCount;
  final int healthyStockCount;
  final double performanceScore;
  final double turnoverRate30Days;
  final String performanceLabel;

  WarehouseMetricsModel({
    required this.warehouseId,
    required this.warehouseName,
    this.location,
    required this.totalProducts,
    required this.totalUnits,
    required this.totalStockValue,
    required this.lowStockCount,
    required this.understockCount,
    required this.overstockCount,
    required this.outOfStockCount,
    required this.healthyStockCount,
    required this.performanceScore,
    required this.turnoverRate30Days,
    required this.performanceLabel,
  });

  factory WarehouseMetricsModel.fromJson(Map<String, dynamic> json) {
    return WarehouseMetricsModel(
      warehouseId: json['warehouseId'] as int,
      warehouseName: json['warehouseName'] as String,
      location: json['location'] as String?,
      totalProducts: json['totalProducts'] as int? ?? 0,
      totalUnits: json['totalUnits'] as int? ?? 0,
      totalStockValue: (json['totalStockValue'] as num?)?.toDouble() ?? 0,
      lowStockCount: json['lowStockCount'] as int? ?? 0,
      understockCount: json['understockCount'] as int? ?? 0,
      overstockCount: json['overstockCount'] as int? ?? 0,
      outOfStockCount: json['outOfStockCount'] as int? ?? 0,
      healthyStockCount: json['healthyStockCount'] as int? ?? 0,
      performanceScore: (json['performanceScore'] as num?)?.toDouble() ?? 0,
      turnoverRate30Days: (json['turnoverRate30Days'] as num?)?.toDouble() ?? 0,
      performanceLabel: json['performanceLabel'] as String? ?? 'UNKNOWN',
    );
  }
}

class RedistributionSuggestionModel {
  final int productId;
  final String productName;
  final int fromWarehouseId;
  final String fromWarehouseName;
  final int fromQuantity;
  final int toWarehouseId;
  final String toWarehouseName;
  final int toQuantity;
  final int suggestedQuantity;
  final int minThreshold;
  final String reason;

  RedistributionSuggestionModel({
    required this.productId,
    required this.productName,
    required this.fromWarehouseId,
    required this.fromWarehouseName,
    required this.fromQuantity,
    required this.toWarehouseId,
    required this.toWarehouseName,
    required this.toQuantity,
    required this.suggestedQuantity,
    required this.minThreshold,
    required this.reason,
  });

  factory RedistributionSuggestionModel.fromJson(Map<String, dynamic> json) {
    return RedistributionSuggestionModel(
      productId: json['productId'] as int,
      productName: json['productName'] as String,
      fromWarehouseId: json['fromWarehouseId'] as int,
      fromWarehouseName: json['fromWarehouseName'] as String,
      fromQuantity: json['fromQuantity'] as int? ?? 0,
      toWarehouseId: json['toWarehouseId'] as int,
      toWarehouseName: json['toWarehouseName'] as String,
      toQuantity: json['toQuantity'] as int? ?? 0,
      suggestedQuantity: json['suggestedQuantity'] as int? ?? 0,
      minThreshold: json['minThreshold'] as int? ?? 0,
      reason: json['reason'] as String,
    );
  }
}
