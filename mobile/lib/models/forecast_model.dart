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
  final int totalOutLast90Days;
  final String? consumptionTrend;
  final String? forecastMethod;
  final String? forecastModelType;
  final double expectedDemand30Days;
  final double confidenceScore;
  final String? shortageRisk;
  final String? estimatedDepletionDate;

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
    this.totalOutLast90Days = 0,
    this.consumptionTrend,
    this.forecastMethod,
    this.forecastModelType,
    this.expectedDemand30Days = 0,
    this.confidenceScore = 0,
    this.shortageRisk,
    this.estimatedDepletionDate,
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
      totalOutLast90Days: json['totalOutLast90Days'] as int? ?? 0,
      consumptionTrend: json['consumptionTrend'] as String?,
      forecastMethod: json['forecastMethod'] as String?,
      forecastModelType: json['forecastModelType'] as String?,
      expectedDemand30Days: (json['expectedDemand30Days'] as num?)?.toDouble() ?? 0,
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0,
      shortageRisk: json['shortageRisk'] as String?,
      estimatedDepletionDate: json['estimatedDepletionDate'] as String?,
    );
  }

  String get modelTypeLabel {
    switch (forecastModelType) {
      case 'ML_PREDICTION':
        return 'ML Prediction';
      case 'MATHEMATICAL_ESTIMATE':
        return 'Mathematical Estimate';
      case 'INSUFFICIENT_DATA':
        return 'Insufficient Data';
      default:
        return forecastModelType ?? 'Estimate';
    }
  }
}
