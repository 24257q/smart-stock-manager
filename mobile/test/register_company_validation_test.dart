import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/register_company_validation.dart';

void main() {
  const valid = (
    companyName: 'Ma Société',
    firstName: 'Jean',
    lastName: 'Dupont',
    email: 'admin@demo.com',
    password: 'password123',
    confirmPassword: 'password123',
  );

  group('RegisterCompanyValidation', () {
    test('returns null when all fields are valid', () {
      expect(
        RegisterCompanyValidation.validate(
          companyName: valid.companyName,
          firstName: valid.firstName,
          lastName: valid.lastName,
          email: valid.email,
          password: valid.password,
          confirmPassword: valid.confirmPassword,
        ),
        isNull,
      );
    });

    test('requires company name', () {
      expect(
        RegisterCompanyValidation.validate(
          companyName: '',
          firstName: valid.firstName,
          lastName: valid.lastName,
          email: valid.email,
          password: valid.password,
          confirmPassword: valid.confirmPassword,
        ),
        'Le nom de l\'entreprise est requis',
      );
    });

    test('requires valid email format', () {
      expect(
        RegisterCompanyValidation.validate(
          companyName: valid.companyName,
          firstName: valid.firstName,
          lastName: valid.lastName,
          email: 'not-an-email',
          password: valid.password,
          confirmPassword: valid.confirmPassword,
        ),
        'Format d\'email invalide',
      );
    });

    test('requires password with minimum length', () {
      expect(
        RegisterCompanyValidation.validate(
          companyName: valid.companyName,
          firstName: valid.firstName,
          lastName: valid.lastName,
          email: valid.email,
          password: 'short',
          confirmPassword: 'short',
        ),
        'Le mot de passe doit contenir au moins 8 caractères',
      );
    });

    test('requires matching confirm password', () {
      expect(
        RegisterCompanyValidation.validate(
          companyName: valid.companyName,
          firstName: valid.firstName,
          lastName: valid.lastName,
          email: valid.email,
          password: valid.password,
          confirmPassword: 'different123',
        ),
        'Les mots de passe ne correspondent pas',
      );
    });
  });
}
