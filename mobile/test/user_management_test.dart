import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/role_permissions.dart';
import 'package:mobile/core/auth/user_form_validation.dart';
import 'package:mobile/models/app_role.dart';

void main() {
  const validCreate = (
    firstName: 'Jean',
    lastName: 'Dupont',
    email: 'user@demo.com',
    password: 'password123',
    role: 'STOCK_MANAGER',
  );

  group('UserFormValidation', () {
    test('returns null for valid create form', () {
      expect(
        UserFormValidation.validate(
          isCreate: true,
          firstName: validCreate.firstName,
          lastName: validCreate.lastName,
          email: validCreate.email,
          password: validCreate.password,
          roleApiValue: validCreate.role,
        ),
        isNull,
      );
    });

    test('requires password on create', () {
      expect(
        UserFormValidation.validate(
          isCreate: true,
          firstName: validCreate.firstName,
          lastName: validCreate.lastName,
          email: validCreate.email,
          password: '',
          roleApiValue: validCreate.role,
        ),
        'Le mot de passe est requis',
      );
    });

    test('allows empty password on edit', () {
      expect(
        UserFormValidation.validate(
          isCreate: false,
          firstName: validCreate.firstName,
          lastName: validCreate.lastName,
          email: validCreate.email,
          password: '',
          roleApiValue: validCreate.role,
        ),
        isNull,
      );
    });

    test('requires role', () {
      expect(
        UserFormValidation.validate(
          isCreate: true,
          firstName: validCreate.firstName,
          lastName: validCreate.lastName,
          email: validCreate.email,
          password: validCreate.password,
          roleApiValue: null,
        ),
        'Le rôle est requis',
      );
    });
  });

  group('canManageUsers route guard logic', () {
    test('COMPANY_ADMIN can manage users', () {
      expect(
        RolePermissions(AppRole.companyAdmin).canManageUsers,
        isTrue,
      );
    });

    test('STOCK_MANAGER cannot manage users', () {
      expect(
        RolePermissions(AppRole.stockManager).canManageUsers,
        isFalse,
      );
    });

    test('INVENTORY_EMPLOYEE cannot manage users', () {
      expect(
        RolePermissions(AppRole.inventoryEmployee).canManageUsers,
        isFalse,
      );
    });

    test('AUDITOR cannot manage users', () {
      expect(
        RolePermissions(AppRole.auditor).canManageUsers,
        isFalse,
      );
    });
  });
}
