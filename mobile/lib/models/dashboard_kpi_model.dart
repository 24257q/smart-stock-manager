class DashboardKpiModel {
  final int totalProducts;
  final int lowStockCount;
  final int outOfStockCount;
  final int unreadNotifications;
  final int totalWarehouses;
  final int totalCategories;
  final double inventoryValue;
  final double inventoryHealthScore;
  final double forecastAccuracy;
  final int predictedStockouts;
  final int productsToReorder;
  final double overstockValue;
  final double deadStockValue;
  final double inventoryTurnover;
  final double averageDailyDemand;
  final double fillRate;
  final double serviceLevel;
  final String demandTrend;
  final List<TrendPoint> demandTrendSeries;

  const DashboardKpiModel({
    required this.totalProducts,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.unreadNotifications,
    required this.totalWarehouses,
    required this.totalCategories,
    required this.inventoryValue,
    required this.inventoryHealthScore,
    required this.forecastAccuracy,
    required this.predictedStockouts,
    required this.productsToReorder,
    required this.overstockValue,
    required this.deadStockValue,
    required this.inventoryTurnover,
    required this.averageDailyDemand,
    required this.fillRate,
    required this.serviceLevel,
    required this.demandTrend,
    required this.demandTrendSeries,
  });

  factory DashboardKpiModel.fromJson(Map<String, dynamic> json) {
    return DashboardKpiModel(
      totalProducts: json['totalProducts'] as int? ?? 0,
      lowStockCount: json['lowStockCount'] as int? ?? 0,
      outOfStockCount: json['outOfStockCount'] as int? ?? 0,
      unreadNotifications: json['unreadNotifications'] as int? ?? 0,
      totalWarehouses: json['totalWarehouses'] as int? ?? 0,
      totalCategories: json['totalCategories'] as int? ?? 0,
      inventoryValue: (json['inventoryValue'] as num?)?.toDouble() ?? 0,
      inventoryHealthScore: (json['inventoryHealthScore'] as num?)?.toDouble() ?? 0,
      forecastAccuracy: (json['forecastAccuracy'] as num?)?.toDouble() ?? 0,
      predictedStockouts: json['predictedStockouts'] as int? ?? 0,
      productsToReorder: json['productsToReorder'] as int? ?? 0,
      overstockValue: (json['overstockValue'] as num?)?.toDouble() ?? 0,
      deadStockValue: (json['deadStockValue'] as num?)?.toDouble() ?? 0,
      inventoryTurnover: (json['inventoryTurnover'] as num?)?.toDouble() ?? 0,
      averageDailyDemand: (json['averageDailyDemand'] as num?)?.toDouble() ?? 0,
      fillRate: (json['fillRate'] as num?)?.toDouble() ?? 0,
      serviceLevel: (json['serviceLevel'] as num?)?.toDouble() ?? 0,
      demandTrend: json['demandTrend'] as String? ?? 'STABLE',
      demandTrendSeries: (json['demandTrendSeries'] as List<dynamic>? ?? [])
          .map((e) => TrendPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TrendPoint {
  final String date;
  final double outboundQuantity;

  const TrendPoint({required this.date, required this.outboundQuantity});

  factory TrendPoint.fromJson(Map<String, dynamic> json) {
    return TrendPoint(
      date: json['date'] as String? ?? '',
      outboundQuantity: (json['outboundQuantity'] as num?)?.toDouble() ?? 0,
    );
  }
}
