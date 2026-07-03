import 'role_permissions.dart';

/// Dashboard nav visibility by role (testable).
class DashboardNavigation {
  DashboardNavigation._();

  static bool showUsers(RolePermissions permissions) =>
      permissions.canManageUsers;

  static bool showCategories(RolePermissions permissions) =>
      permissions.canManageCategories;

  static bool showWarehouses(RolePermissions permissions) =>
      permissions.canManageWarehouses;

  static bool showMovementIn(RolePermissions permissions) =>
      permissions.canPerformStockMovements;

  static bool showMovementOut(RolePermissions permissions) =>
      permissions.canPerformStockMovements;

  static bool showMovementTransfer(RolePermissions permissions) =>
      permissions.canPerformStockMovements;

  static bool showMovementAdjustment(RolePermissions permissions) =>
      permissions.canAdjustStock;

  static bool showScanner(RolePermissions permissions) =>
      permissions.canUseScanner;
}
