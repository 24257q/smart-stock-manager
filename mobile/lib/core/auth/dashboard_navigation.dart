import 'role_permissions.dart';

/// Dashboard nav visibility by role (testable).
class DashboardNavigation {
  DashboardNavigation._();

  static bool showUsers(RolePermissions permissions) =>
      permissions.canManageUsers;

  static bool showCategories(RolePermissions permissions) =>
      permissions.canManageCategories;

  static bool showWarehouses(RolePermissions permissions) =>
      permissions.canViewWarehouses;

  static bool showWarehouseIntelligence(RolePermissions permissions) =>
      permissions.canViewAdminModules &&
      permissions.canManageWarehouses;

  static bool showProducts(RolePermissions permissions) =>
      permissions.canViewAdminModules;

  static bool showMovementIn(RolePermissions permissions) =>
      permissions.canPerformStockMovements;

  static bool showMovementOut(RolePermissions permissions) =>
      permissions.canPerformStockMovements;

  static bool showMovementTransfer(RolePermissions permissions) =>
      permissions.canPerformTransfers;

  static bool showMovementAdjustment(RolePermissions permissions) =>
      permissions.canAdjustStock;

  static bool showScanner(RolePermissions permissions) =>
      permissions.canUseScanner;

  static bool showForecast(RolePermissions permissions) =>
      permissions.canViewForecast;

  static bool showAuditLogs(RolePermissions permissions) =>
      permissions.canViewAdminModules;

  static bool showTransportTasks(RolePermissions permissions) =>
      permissions.isStockTransporter;

  static bool showFullDashboard(RolePermissions permissions) =>
      !permissions.isStockTransporter;
}
