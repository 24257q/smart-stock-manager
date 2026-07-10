import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/assignable_user_roles.dart';
import 'package:mobile/models/app_role.dart';

void main() {
  group('AssignableUserRoles', () {
    test('excludes SUPER_ADMIN from assignable roles', () {
      expect(
        AssignableUserRoles.values.contains(AppRole.superAdmin),
        isFalse,
      );
      expect(AssignableUserRoles.values, hasLength(5));
    });

    test('includes company-scoped roles only', () {
      expect(AssignableUserRoles.values, contains(AppRole.companyAdmin));
      expect(AssignableUserRoles.values, contains(AppRole.stockManager));
      expect(AssignableUserRoles.values, contains(AppRole.inventoryEmployee));
      expect(AssignableUserRoles.values, contains(AppRole.stockTransporter));
      expect(AssignableUserRoles.values, contains(AppRole.auditor));
    });

    test('provides French labels for API roles', () {
      expect(
        AssignableUserRoles.labelForApiValue('COMPANY_ADMIN'),
        'Administrateur entreprise',
      );
      expect(
        AssignableUserRoles.labelForApiValue('STOCK_MANAGER'),
        'Responsable stock',
      );
      expect(
        AssignableUserRoles.labelForApiValue('INVENTORY_EMPLOYEE'),
        'Employé inventaire',
      );
      expect(
        AssignableUserRoles.labelForApiValue('STOCK_TRANSPORTER'),
        'Transporteur stock',
      );
      expect(
        AssignableUserRoles.labelForApiValue('AUDITOR'),
        'Auditeur',
      );
    });
  });
}
