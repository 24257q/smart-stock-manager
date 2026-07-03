class ProductModel {
  final int id;
  final int companyId;
  final int? categoryId;
  final String? categoryName;
  final String name;
  final String? reference;
  final String? barcode;
  final String? qrCode;
  final double? price;
  final int? minThreshold;
  final String? unit;
  final String? description;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProductModel({
    required this.id,
    required this.companyId,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.reference,
    this.barcode,
    this.qrCode,
    this.price,
    this.minThreshold,
    this.unit,
    this.description,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int,
      categoryId: json['categoryId'] as int?,
      categoryName: json['categoryName'] as String?,
      name: json['name'] as String,
      reference: json['reference'] as String?,
      barcode: json['barcode'] as String?,
      qrCode: json['qrCode'] as String?,
      price: json['price'] != null
          ? double.parse(json['price'].toString())
          : null,
      minThreshold: json['minThreshold'] as int?,
      unit: json['unit'] as String?,
      description: json['description'] as String?,
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }
}
