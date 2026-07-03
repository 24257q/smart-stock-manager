import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/assignable_user_roles.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/navigation_tile.dart';
import '../../widgets/status_badge.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.logout();
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                            child: const Icon(
                              Icons.person_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.fullName ?? 'Utilisateur',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                StatusBadge(
                                  label: user?.role != null
                                      ? AssignableUserRoles.labelForApiValue(user!.role)
                                      : '-',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _InfoRow(icon: Icons.email_outlined, label: user?.email ?? '-'),
                      if (user?.companyName != null)
                        _InfoRow(
                          icon: Icons.business_outlined,
                          label: user!.companyName!,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                NavigationTile(
                  title: 'Catégories',
                  description: 'Gérer les catégories produits',
                  icon: Icons.category_outlined,
                  iconColor: AppColors.statPurple,
                  onTap: () => context.push('/categories'),
                ),
                const SizedBox(height: AppSpacing.sm),
                NavigationTile(
                  title: 'Entrepôts',
                  description: 'Gérer les sites de stockage',
                  icon: Icons.store_outlined,
                  iconColor: AppColors.statTeal,
                  onTap: () => context.push('/warehouses'),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Déconnexion',
                  expanded: true,
                  variant: AppButtonVariant.outlined,
                  icon: Icons.logout_rounded,
                  onPressed: () => _logout(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
