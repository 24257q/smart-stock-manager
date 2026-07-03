import '../../models/app_role.dart';

/// Permission rules aligned with backend `CurrentUserService` and service-layer checks.
///
/// [AppRole.superAdmin] is rejected at login in Flutter; all `can*` getters return false
/// for unsupported roles (null or super admin).
class RolePermissions {
  final AppRole? role;

  const RolePermissions(this.role);

  /// Roles that can use the Flutter app after login (excludes SUPER_ADMIN).
  bool get isFlutterSupported =>
      role != null && role != AppRole.superAdmin;

  bool get isSuperAdmin => role == AppRole.superAdmin;

  bool get isCompanyAdmin => role == AppRole.companyAdmin;

  bool get isStockManager => role == AppRole.stockManager;

  bool get isInventoryEmployee => role == AppRole.inventoryEmployee;

  bool get isAuditor => role == AppRole.auditor;

  bool get isReadOnly => isAuditor;

  bool get canManageUsers => isCompanyAdmin;

  bool get canManageCategories => isCompanyAdmin;

  bool get canManageWarehouses => isCompanyAdmin;

  bool get canManageProducts =>
      isCompanyAdmin || isStockManager;

  bool get canPerformStockMovements =>
      isCompanyAdmin || isStockManager || isInventoryEmployee;

  bool get canAdjustStock => isCompanyAdmin || isStockManager;

  /// View alert list (mark-as-read is a separate write; AUDITOR may view only).
  bool get canViewAlerts => isFlutterSupported;

  /// View forecast / movement history (read-only modules).
  bool get canViewForecast => isFlutterSupported;

  /// Open scanner / manual barcode lookup (all supported roles).
  bool get canUseScanner => isFlutterSupported;
}
