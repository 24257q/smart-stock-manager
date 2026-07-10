import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/assignable_user_roles.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/navigation_tile.dart';
import '../../widgets/status_badge.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await context.read<NotificationProvider>().onUserLoggedOut();
    await auth.logout();
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthProvider>().currentUser;
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.pagePadding(context)),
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
                      Text(l10n.account, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                            child: const Icon(Icons.person_rounded, color: AppColors.primary),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.fullName ?? l10n.user,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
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
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.appearance, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.darkMode),
                        secondary: const Icon(Icons.dark_mode_outlined),
                        value: settings.themeMode == ThemeMode.dark,
                        onChanged: (enabled) {
                          settings.setThemeMode(
                            enabled ? ThemeMode.dark : ThemeMode.light,
                          );
                        },
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.language_outlined),
                        title: Text(l10n.language),
                        subtitle: Text(
                          settings.locale.languageCode == 'en'
                              ? l10n.english
                              : l10n.french,
                        ),
                        trailing: DropdownButton<String>(
                          value: settings.locale.languageCode,
                          underline: const SizedBox.shrink(),
                          items: [
                            DropdownMenuItem(value: 'fr', child: Text(l10n.french)),
                            DropdownMenuItem(value: 'en', child: Text(l10n.english)),
                          ],
                          onChanged: (code) {
                            if (code != null) {
                              settings.setLocale(Locale(code));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                NavigationTile(
                  title: l10n.changePassword,
                  description: l10n.changePasswordDesc,
                  icon: Icons.lock_outline,
                  iconColor: AppColors.primary,
                  onTap: () => context.push('/settings/change-password'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.shortcuts, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                NavigationTile(
                  title: l10n.categories,
                  description: l10n.manageCategories,
                  icon: Icons.category_outlined,
                  iconColor: AppColors.statPurple,
                  onTap: () => context.push('/categories'),
                ),
                const SizedBox(height: AppSpacing.sm),
                NavigationTile(
                  title: l10n.warehouses,
                  description: l10n.manageWarehouses,
                  icon: Icons.store_outlined,
                  iconColor: AppColors.statTeal,
                  onTap: () => context.push('/warehouses'),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: l10n.logout,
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
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
