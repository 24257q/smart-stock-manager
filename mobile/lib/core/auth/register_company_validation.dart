/// Client-side validation for company registration form.
class RegisterCompanyValidation {
  static const int minPasswordLength = 8;

  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Returns the first validation error in French, or null if valid.
  static String? validate({
    required String companyName,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    if (companyName.trim().isEmpty) {
      return 'Le nom de l\'entreprise est requis';
    }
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
    if (password.isEmpty) {
      return 'Le mot de passe est requis';
    }
    if (password.length < minPasswordLength) {
      return 'Le mot de passe doit contenir au moins $minPasswordLength caractères';
    }
    if (confirmPassword.isEmpty) {
      return 'La confirmation du mot de passe est requise';
    }
    if (password != confirmPassword) {
      return 'Les mots de passe ne correspondent pas';
    }
    return null;
  }
}
