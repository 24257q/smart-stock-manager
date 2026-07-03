import 'package:flutter/material.dart';

import '../../core/auth/assignable_user_roles.dart';
import '../../core/auth/user_form_validation.dart';
import '../../core/network/api_exception.dart';
import '../../models/app_role.dart';
import '../../services/user_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class UserFormScreen extends StatefulWidget {
  final int? userId;

  const UserFormScreen({super.key, this.userId});

  bool get isCreate => userId == null;

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final UserService _userService = UserService();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  AppRole? _selectedRole;
  bool _active = true;

  bool _isLoading = false;
  String? _loadError;
  bool _isSaving = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selectedRole = AssignableUserRoles.values.first;
    if (widget.userId != null) {
      _loadUser();
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final user = await _userService.getUserById(widget.userId!);
      final role = user.appRole;
      setState(() {
        _firstNameController.text = user.firstName;
        _lastNameController.text = user.lastName;
        _emailController.text = user.email;
        _active = user.active;
        _selectedRole = role != null && AssignableUserRoles.includes(role)
            ? role
            : AssignableUserRoles.values.first;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _loadError = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _loadError = 'Impossible de charger l\'utilisateur';
        _isLoading = false;
      });
    }
  }

  Future<void> _submit() async {
    final validationError = UserFormValidation.validate(
      isCreate: widget.isCreate,
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      roleApiValue: _selectedRole?.apiValue,
    );

    if (validationError != null) {
      setState(() => _validationError = validationError);
      return;
    }

    setState(() {
      _validationError = null;
      _isSaving = true;
    });

    try {
      if (widget.isCreate) {
        await _userService.createUser(
          email: _emailController.text,
          password: _passwordController.text,
          firstName: _firstNameController.text,
          lastName: _lastNameController.text,
          role: _selectedRole!.apiValue,
          active: _active,
        );
      } else {
        await _userService.updateUser(
          id: widget.userId!,
          email: _emailController.text,
          firstName: _firstNameController.text,
          lastName: _lastNameController.text,
          role: _selectedRole!.apiValue,
          active: _active,
          password: _passwordController.text.isEmpty
              ? null
              : _passwordController.text,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isCreate
                ? 'Utilisateur créé avec succès'
                : 'Utilisateur modifié avec succès',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Erreur lors de l\'enregistrement'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isCreate ? 'Nouvel utilisateur' : 'Modifier l\'utilisateur'),
        ),
        body: const LoadingView(),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isCreate ? 'Nouvel utilisateur' : 'Modifier l\'utilisateur'),
        ),
        body: ErrorView(message: _loadError!, onRetry: _loadUser),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCreate ? 'Nouvel utilisateur' : 'Modifier l\'utilisateur'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _firstNameController,
              label: 'Prénom *',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _lastNameController,
              label: 'Nom *',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _emailController,
              label: 'Email *',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _passwordController,
              label: widget.isCreate ? 'Mot de passe *' : 'Nouveau mot de passe',
              obscureText: true,
              helperText: widget.isCreate
                  ? 'Minimum ${UserFormValidation.minPasswordLength} caractères'
                  : 'Laisser vide pour conserver le mot de passe actuel',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<AppRole>(
              key: ValueKey(_selectedRole),
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Rôle *',
                border: OutlineInputBorder(),
              ),
              items: AssignableUserRoles.values
                  .map(
                    (role) => DropdownMenuItem(
                      value: role,
                      child: Text(AssignableUserRoles.labelFor(role)),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _selectedRole = value),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Compte actif'),
              subtitle: Text(_active ? 'Actif' : 'Inactif'),
              value: _active,
              onChanged: _isSaving ? null : (value) => setState(() => _active = value),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 16),
              Text(
                _validationError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            AppButton(
              label: widget.isCreate ? 'Créer l\'utilisateur' : 'Enregistrer',
              isLoading: _isSaving,
              expanded: true,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
