class RoutePointModel {
  final double latitude;
  final double longitude;

  const RoutePointModel({
    required this.latitude,
    required this.longitude,
  });

  factory RoutePointModel.fromJson(Map<String, dynamic> json) {
    return RoutePointModel(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

class RouteModel {
  final int distanceMeters;
  final int durationSeconds;
  final List<RoutePointModel> path;
  final String? summary;
  final DateTime? estimatedArrival;
  final int alternativesConsidered;
  final bool fromCache;

  const RouteModel({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.path,
    this.summary,
    this.estimatedArrival,
    this.alternativesConsidered = 1,
    this.fromCache = false,
  });

  factory RouteModel.fromJson(Map<String, dynamic> json) {
    return RouteModel(
      distanceMeters: json['distanceMeters'] as int? ?? 0,
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      path: (json['path'] as List? ?? [])
          .map((e) => RoutePointModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: json['summary'] as String?,
      estimatedArrival: json['estimatedArrival'] != null
          ? DateTime.tryParse(json['estimatedArrival'] as String)
          : null,
      alternativesConsidered: json['alternativesConsidered'] as int? ?? 1,
      fromCache: json['fromCache'] as bool? ?? false,
    );
  }

  double get distanceKm => distanceMeters / 1000;

  int get durationMinutes => (durationSeconds / 60).ceil();

  String get displaySummary {
    if (summary != null && summary!.isNotEmpty) {
      return summary!;
    }
    return '${distanceKm.toStringAsFixed(1)} km • $durationMinutes min';
  }
}
