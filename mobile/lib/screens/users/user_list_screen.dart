import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/assignable_user_roles.dart';
import '../../core/network/api_exception.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final UserService _userService = UserService();

  bool _isLoading = true;
  String? _errorMessage;
  List<UserModel> _users = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final users = await _userService.getUsers();
      if (!mounted) return;
      setState(() {
        _users = users;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Impossible de charger les utilisateurs';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmDelete(UserModel user) async {
    final currentUserId = context.read<AuthProvider>().currentUser?.id;
    if (user.id == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vous ne pouvez pas supprimer votre propre compte'),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'utilisateur'),
        content: Text(
          'Voulez-vous vraiment supprimer ${user.fullName} (${user.email}) ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _userService.deleteUser(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Utilisateur supprimé avec succès')),
      );
      _loadUsers();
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
          content: const Text('Erreur lors de la suppression'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _openCreate() async {
    final created = await context.push<bool>('/users/new');
    if (created == true && mounted) {
      _loadUsers();
    }
  }

  Future<void> _openEdit(UserModel user) async {
    final updated = await context.push<bool>('/users/${user.id}/edit');
    if (updated == true && mounted) {
      _loadUsers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des utilisateurs')),
      body: _isLoading
          ? const LoadingView(message: 'Chargement des utilisateurs...')
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadUsers)
              : _users.isEmpty
                  ? EmptyView(
                      message: 'Aucun utilisateur disponible.',
                      icon: Icons.people_outline,
                      buttonLabel: 'Ajouter un utilisateur',
                      onButtonPressed: _openCreate,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadUsers,
                      child: ListView.separated(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        itemCount: _users.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          final compact = Responsive.isPhone(context);
                          final roleLabel =
                              AssignableUserRoles.labelForApiValue(user.role);

                          Widget badges({bool wrap = false}) {
                            final badges = [
                              StatusBadge(label: roleLabel),
                              StatusBadge(
                                label: user.active ? 'Actif' : 'Inactif',
                                variant: user.active
                                    ? StatusBadgeVariant.success
                                    : StatusBadgeVariant.neutral,
                              ),
                            ];
                            if (wrap) {
                              return Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: badges,
                              );
                            }
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 160),
                                  child: badges[0],
                                ),
                                const SizedBox(width: 4),
                                badges[1],
                              ],
                            );
                          }

                          Widget actionsRow() => Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => _openEdit(user),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    color: AppColors.danger,
                                    onPressed: () => _confirmDelete(user),
                                  ),
                                ],
                              );

                          return ListItemCard(
                            title: user.fullName,
                            subtitle: user.email,
                            leadingIcon: Icons.person_outline,
                            leadingColor: AppColors.primary,
                            trailing: compact
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      badges(),
                                      actionsRow(),
                                    ],
                                  ),
                            footer: compact
                                ? Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      badges(wrap: true),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: actionsRow(),
                                      ),
                                    ],
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
      floatingActionButton: _users.isNotEmpty
          ? FloatingActionButton(
              onPressed: _openCreate,
              child: const Icon(Icons.person_add),
            )
          : null,
    );
  }
}
