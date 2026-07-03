class CompanyModel {
  final int id;
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final bool active;

  const CompanyModel({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.email,
    required this.active,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      id: json['id'] as int,
      name: json['name'] as String,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      active: json['active'] as bool? ?? true,
    );
  }
}
