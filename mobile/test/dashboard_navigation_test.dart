import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/assignable_user_roles.dart';
import 'package:mobile/core/auth/dashboard_navigation.dart';
import 'package:mobile/core/auth/role_permissions.dart';
import 'package:mobile/models/app_role.dart';

void main() {
  group('Dashboard navigation visibility', () {
    test('COMPANY_ADMIN sees admin and movement actions', () {
      final p = RolePermissions(AppRole.companyAdmin);
      expect(DashboardNavigation.showUsers(p), isTrue);
      expect(DashboardNavigation.showCategories(p), isTrue);
      expect(DashboardNavigation.showWarehouses(p), isTrue);
      expect(DashboardNavigation.showMovementIn(p), isTrue);
      expect(DashboardNavigation.showMovementAdjustment(p), isTrue);
      expect(DashboardNavigation.showScanner(p), isTrue);
    });

    test('STOCK_MANAGER sees products movement and adjustment but not users', () {
      final p = RolePermissions(AppRole.stockManager);
      expect(DashboardNavigation.showUsers(p), isFalse);
      expect(DashboardNavigation.showCategories(p), isFalse);
      expect(DashboardNavigation.showWarehouses(p), isFalse);
      expect(p.canManageProducts, isTrue);
      expect(DashboardNavigation.showMovementIn(p), isTrue);
      expect(DashboardNavigation.showMovementAdjustment(p), isTrue);
    });

    test('INVENTORY_EMPLOYEE sees basic movements but not adjustment', () {
      final p = RolePermissions(AppRole.inventoryEmployee);
      expect(DashboardNavigation.showMovementIn(p), isTrue);
      expect(DashboardNavigation.showMovementTransfer(p), isTrue);
      expect(DashboardNavigation.showMovementAdjustment(p), isFalse);
      expect(p.canManageProducts, isFalse);
      expect(DashboardNavigation.showUsers(p), isFalse);
    });

    test('AUDITOR is read-only with view access only', () {
      final p = RolePermissions(AppRole.auditor);
      expect(p.isReadOnly, isTrue);
      expect(p.canManageProducts, isFalse);
      expect(p.canPerformStockMovements, isFalse);
      expect(DashboardNavigation.showMovementIn(p), isFalse);
      expect(DashboardNavigation.showMovementAdjustment(p), isFalse);
      expect(DashboardNavigation.showScanner(p), isTrue);
      expect(DashboardNavigation.showUsers(p), isFalse);
    });
  });

  group('Assignable roles for user management UI', () {
    test('role dropdown excludes SUPER_ADMIN', () {
      expect(AssignableUserRoles.values.contains(AppRole.superAdmin), isFalse);
    });
  });
}
