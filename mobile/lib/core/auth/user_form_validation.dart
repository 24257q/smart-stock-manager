class UserFormValidation {
  static const int minPasswordLength = 8;

  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Returns the first validation error in French, or null if valid.
  static String? validate({
    required bool isCreate,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String? roleApiValue,
  }) {
    if (firstName.trim().isEmpty) {
      return 'Le prénom est requis';
    }
    if (lastName.trim().isEmpty) {
      return 'Le nom est requis';
    }
    if (email.trim().isEmpty) {
      return 'L\'email est requis';
    }
    if (!_emailPattern.hasMatch(email.trim())) {
      return 'Format d\'email invalide';
    }
    if (isCreate && password.isEmpty) {
      return 'Le mot de passe est requis';
    }
    if (password.isNotEmpty && password.length < minPasswordLength) {
      return 'Le mot de passe doit contenir au moins $minPasswordLength caractères';
    }
    if (roleApiValue == null || roleApiValue.isEmpty) {
      return 'Le rôle est requis';
    }
    return null;
  }
}
