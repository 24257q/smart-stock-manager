import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/register_company_validation.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/form_screen_layout.dart';
import '../../widgets/info_banner.dart';

class RegisterCompanyScreen extends StatefulWidget {
  const RegisterCompanyScreen({super.key});

  @override
  State<RegisterCompanyScreen> createState() => _RegisterCompanyScreenState();
}

class _RegisterCompanyScreenState extends State<RegisterCompanyScreen> {
  final AuthService _authService = AuthService();

  final _companyNameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  String? _validationError;

  @override
  void dispose() {
    _companyNameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final validationError = RegisterCompanyValidation.validate(
      companyName: _companyNameController.text,
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
    );

    if (validationError != null) {
      setState(() => _validationError = validationError);
      return;
    }

    setState(() {
      _validationError = null;
      _isLoading = true;
    });

    try {
      await _authService.registerCompany(
        companyName: _companyNameController.text,
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Entreprise créée avec succès. Connectez-vous avec votre compte administrateur.',
          ),
        ),
      );
      context.go('/login');
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la création de l\'entreprise'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer une entreprise')),
      body: FormScreenLayout(
        maxWidth: AppSpacing.maxFormWidth + 80,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Inscrivez votre entreprise',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Créez le compte administrateur de votre société.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _companyNameController,
                  label: 'Nom de l\'entreprise *',
                  prefixIcon: Icons.business_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _firstNameController,
                  label: 'Prénom *',
                  prefixIcon: Icons.person_outline,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _lastNameController,
                  label: 'Nom *',
                  prefixIcon: Icons.person_outline,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _emailController,
                  label: 'Email *',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _passwordController,
                  label: 'Mot de passe *',
                  obscureText: true,
                  enablePasswordToggle: true,
                  prefixIcon: Icons.lock_outline_rounded,
                  helperText:
                      'Minimum ${RegisterCompanyValidation.minPasswordLength} caractères',
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirmer le mot de passe *',
                  obscureText: true,
                  enablePasswordToggle: true,
                  prefixIcon: Icons.lock_outline_rounded,
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  InfoBanner.error(message: _validationError!),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Créer l\'entreprise',
                  isLoading: _isLoading,
                  expanded: true,
                  icon: Icons.add_business_rounded,
                  onPressed: _handleRegister,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _isLoading ? null : () => context.go('/login'),
                  child: const Text('Déjà un compte ? Se connecter'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
