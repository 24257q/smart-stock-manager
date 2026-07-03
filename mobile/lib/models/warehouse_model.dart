class WarehouseModel {
  final int id;
  final int companyId;
  final String name;
  final String? location;
  final String? description;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const WarehouseModel({
    required this.id,
    required this.companyId,
    required this.name,
    this.location,
    this.description,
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
      description: json['description'] as String?,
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
      'description': description,
      'active': active,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
