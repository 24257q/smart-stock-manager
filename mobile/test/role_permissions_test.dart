import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/role_permissions.dart';
import 'package:mobile/models/app_role.dart';

void main() {
  group('AppRole.fromString', () {
    test('parses backend role names', () {
      expect(AppRole.fromString('COMPANY_ADMIN'), AppRole.companyAdmin);
      expect(AppRole.fromString('STOCK_MANAGER'), AppRole.stockManager);
      expect(AppRole.fromString('INVENTORY_EMPLOYEE'), AppRole.inventoryEmployee);
      expect(AppRole.fromString('STOCK_TRANSPORTER'), AppRole.stockTransporter);
      expect(AppRole.fromString('AUDITOR'), AppRole.auditor);
      expect(AppRole.fromString('SUPER_ADMIN'), AppRole.superAdmin);
    });

    test('returns null for unknown or empty values', () {
      expect(AppRole.fromString(null), isNull);
      expect(AppRole.fromString(''), isNull);
      expect(AppRole.fromString('INVENTORY_MANAGER'), isNull);
    });
  });

  group('COMPANY_ADMIN', () {
    final p = RolePermissions(AppRole.companyAdmin);

    test('has full company permissions', () {
      expect(p.isCompanyAdmin, isTrue);
      expect(p.isReadOnly, isFalse);
      expect(p.canManageUsers, isTrue);
      expect(p.canManageProducts, isTrue);
      expect(p.canManageCategories, isTrue);
      expect(p.canManageWarehouses, isTrue);
      expect(p.canPerformStockMovements, isTrue);
      expect(p.canAdjustStock, isTrue);
      expect(p.canViewAlerts, isTrue);
      expect(p.canViewForecast, isTrue);
      expect(p.canUseScanner, isTrue);
      expect(p.isFlutterSupported, isTrue);
    });
  });

  group('STOCK_MANAGER', () {
    final p = RolePermissions(AppRole.stockManager);

    test('can manage products and stock but not users or master data', () {
      expect(p.isStockManager, isTrue);
      expect(p.canManageProducts, isTrue);
      expect(p.canPerformStockMovements, isTrue);
      expect(p.canAdjustStock, isTrue);
      expect(p.canManageUsers, isFalse);
      expect(p.canManageCategories, isFalse);
      expect(p.canManageWarehouses, isFalse);
      expect(p.canViewAlerts, isTrue);
      expect(p.canViewForecast, isTrue);
      expect(p.canUseScanner, isTrue);
    });
  });

  group('INVENTORY_EMPLOYEE', () {
    final p = RolePermissions(AppRole.inventoryEmployee);

    test('can perform basic movements but not admin or product CRUD', () {
      expect(p.isInventoryEmployee, isTrue);
      expect(p.canPerformStockMovements, isTrue);
      expect(p.canAdjustStock, isFalse);
      expect(p.canManageProducts, isFalse);
      expect(p.canManageUsers, isFalse);
      expect(p.canManageCategories, isFalse);
      expect(p.canManageWarehouses, isFalse);
      expect(p.isReadOnly, isFalse);
      expect(p.canViewAlerts, isTrue);
      expect(p.canUseScanner, isTrue);
    });
  });

  group('STOCK_TRANSPORTER', () {
    final p = RolePermissions(AppRole.stockTransporter);

    test('can only access deliveries — no stocks, notifications, or admin', () {
      expect(p.isStockTransporter, isTrue);
      expect(p.canPerformTransfers, isTrue);
      expect(p.canPerformStockMovements, isFalse);
      expect(p.canAdjustStock, isFalse);
      expect(p.canManageProducts, isFalse);
      expect(p.canManageUsers, isFalse);
      expect(p.canViewWarehouses, isFalse);
      expect(p.canViewStocks, isFalse);
      expect(p.canViewAlerts, isFalse);
      expect(p.canViewMovementHistory, isFalse);
      expect(p.canViewForecast, isFalse);
      expect(p.canUseScanner, isFalse);
      expect(p.canViewAdminModules, isFalse);
    });
  });

  group('AUDITOR', () {
    final p = RolePermissions(AppRole.auditor);

    test('is read-only for writes but can view data', () {
      expect(p.isAuditor, isTrue);
      expect(p.isReadOnly, isTrue);
      expect(p.canPerformStockMovements, isFalse);
      expect(p.canAdjustStock, isFalse);
      expect(p.canManageProducts, isFalse);
      expect(p.canManageUsers, isFalse);
      expect(p.canViewAlerts, isTrue);
      expect(p.canViewForecast, isTrue);
      expect(p.canUseScanner, isTrue);
    });
  });

  group('SUPER_ADMIN', () {
    final p = RolePermissions(AppRole.superAdmin);

    test('is unsupported in Flutter runtime — no operational permissions', () {
      expect(p.isSuperAdmin, isTrue);
      expect(p.isFlutterSupported, isFalse);
      expect(p.canManageUsers, isFalse);
      expect(p.canManageProducts, isFalse);
      expect(p.canManageCategories, isFalse);
      expect(p.canManageWarehouses, isFalse);
      expect(p.canPerformStockMovements, isFalse);
      expect(p.canAdjustStock, isFalse);
      expect(p.canViewAlerts, isFalse);
      expect(p.canViewForecast, isFalse);
      expect(p.canUseScanner, isFalse);
    });
  });

  group('null role', () {
    final p = RolePermissions(null);

    test('denies all permissions', () {
      expect(p.isFlutterSupported, isFalse);
      expect(p.canManageUsers, isFalse);
      expect(p.canPerformStockMovements, isFalse);
      expect(p.canViewForecast, isFalse);
    });
  });
}
