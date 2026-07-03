import 'app_role.dart';

class UserModel {
  final int id;
  final int? companyId;
  final String? companyName;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.id,
    this.companyId,
    this.companyName,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  AppRole? get appRole => AppRole.fromString(role);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      companyId: json['companyId'] as int?,
      companyName: json['companyName'] as String?,
      email: json['email'] as String,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      role: json['role'] as String? ?? '',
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
