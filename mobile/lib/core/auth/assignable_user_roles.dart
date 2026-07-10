import '../../models/app_role.dart';

/// Roles that a [COMPANY_ADMIN] may assign via `/api/users` (excludes SUPER_ADMIN).
class AssignableUserRoles {
  AssignableUserRoles._();

  static const List<AppRole> values = [
    AppRole.companyAdmin,
    AppRole.stockManager,
    AppRole.inventoryEmployee,
    AppRole.stockTransporter,
    AppRole.auditor,
  ];

  static bool includes(AppRole role) => values.contains(role);

  static String labelFor(AppRole role) {
    switch (role) {
      case AppRole.companyAdmin:
        return 'Administrateur entreprise';
      case AppRole.stockManager:
        return 'Responsable stock';
      case AppRole.inventoryEmployee:
        return 'Employé inventaire';
      case AppRole.stockTransporter:
        return 'Transporteur stock';
      case AppRole.auditor:
        return 'Auditeur';
      case AppRole.superAdmin:
        return 'Super administrateur';
    }
  }

  static String labelForApiValue(String apiValue) {
    final role = AppRole.fromString(apiValue);
    if (role == null) return apiValue;
    return labelFor(role);
  }
}
