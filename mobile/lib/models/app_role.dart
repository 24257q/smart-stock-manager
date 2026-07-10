/// Backend roles (`user_role` enum). Use [AppRole.stockManager], not INVENTORY_MANAGER.
enum AppRole {
  superAdmin,
  companyAdmin,
  stockManager,
  inventoryEmployee,
  stockTransporter,
  auditor;

  /// Parses API role string (e.g. `COMPANY_ADMIN`).
  static AppRole? fromString(String? value) {
    if (value == null || value.isEmpty) return null;
    switch (value) {
      case 'SUPER_ADMIN':
        return AppRole.superAdmin;
      case 'COMPANY_ADMIN':
        return AppRole.companyAdmin;
      case 'STOCK_MANAGER':
        return AppRole.stockManager;
      case 'INVENTORY_EMPLOYEE':
        return AppRole.inventoryEmployee;
      case 'STOCK_TRANSPORTER':
        return AppRole.stockTransporter;
      case 'AUDITOR':
        return AppRole.auditor;
      default:
        return null;
    }
  }

  /// Wire format sent by the backend API.
  String get apiValue {
    switch (this) {
      case AppRole.superAdmin:
        return 'SUPER_ADMIN';
      case AppRole.companyAdmin:
        return 'COMPANY_ADMIN';
      case AppRole.stockManager:
        return 'STOCK_MANAGER';
      case AppRole.inventoryEmployee:
        return 'INVENTORY_EMPLOYEE';
      case AppRole.stockTransporter:
        return 'STOCK_TRANSPORTER';
      case AppRole.auditor:
        return 'AUDITOR';
    }
  }
}
