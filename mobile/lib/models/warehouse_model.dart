class WarehouseModel {
  final int id;
  final int companyId;
  final String name;
  final String? location;
  final double? latitude;
  final double? longitude;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const WarehouseModel({
    required this.id,
    required this.companyId,
    required this.name,
    this.location,
    this.latitude,
    this.longitude,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  factory WarehouseModel.fromJson(Map<String, dynamic> json) {
    return WarehouseModel(
      id: json['id'] as int? ?? 0,
      companyId: json['companyId'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      location: json['location'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'name': name,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'active': active,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  bool get hasCoordinates => latitude != null && longitude != null;
}
