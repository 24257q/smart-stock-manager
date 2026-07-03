enum ForecastStatus {
  insufficientData,
  safe,
  warning,
  critical;

  static ForecastStatus fromJson(String? value) {
    switch (value) {
      case 'INSUFFICIENT_DATA':
        return ForecastStatus.insufficientData;
      case 'SAFE':
        return ForecastStatus.safe;
      case 'WARNING':
        return ForecastStatus.warning;
      case 'CRITICAL':
        return ForecastStatus.critical;
      default:
        return ForecastStatus.insufficientData;
    }
  }

  String toJson() {
    switch (this) {
      case ForecastStatus.insufficientData:
        return 'INSUFFICIENT_DATA';
      case ForecastStatus.safe:
        return 'SAFE';
      case ForecastStatus.warning:
        return 'WARNING';
      case ForecastStatus.critical:
        return 'CRITICAL';
    }
  }

  String get label {
    switch (this) {
      case ForecastStatus.insufficientData:
        return 'Données insuffisantes';
      case ForecastStatus.safe:
        return 'Stock sécurisé';
      case ForecastStatus.warning:
        return 'Attention';
      case ForecastStatus.critical:
        return 'Critique';
    }
  }
}

class ForecastModel {
  final int productId;
  final String? productName;
  final int currentStock;
  final int totalOutLast30Days;
  final double averageDailyConsumption;
  final double? estimatedDaysRemaining;
  final int suggestedOrderQuantity;
  final ForecastStatus status;
  final String? message;

  const ForecastModel({
    required this.productId,
    this.productName,
    required this.currentStock,
    required this.totalOutLast30Days,
    required this.averageDailyConsumption,
    this.estimatedDaysRemaining,
    required this.suggestedOrderQuantity,
    required this.status,
    this.message,
  });

  factory ForecastModel.fromJson(Map<String, dynamic> json) {
    return ForecastModel(
      productId: json['productId'] as int,
      productName: json['productName'] as String?,
      currentStock: json['currentStock'] as int? ?? 0,
      totalOutLast30Days: json['totalOutLast30Days'] as int? ?? 0,
      averageDailyConsumption:
          (json['averageDailyConsumption'] as num?)?.toDouble() ?? 0,
      estimatedDaysRemaining:
          (json['estimatedDaysRemaining'] as num?)?.toDouble(),
      suggestedOrderQuantity: json['suggestedOrderQuantity'] as int? ?? 0,
      status: ForecastStatus.fromJson(json['status'] as String?),
      message: json['message'] as String?,
    );
  }
}
