import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/assignable_user_roles.dart';
import '../../core/auth/dashboard_navigation.dart';
import '../../core/auth/role_permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/navigation_tile.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadSummary();
    });
  }

  Future<void> _logout() async {
    final auth = context.read<AuthProvider>();
    await auth.logout();
    if (mounted) context.go('/login');
  }

  int _statColumns(double width) {
    if (width >= 900) return 4;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();
    final user = auth.currentUser;
    final permissions = RolePermissions(user?.appRole);
    final fullName = '${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim();
    final roleLabel = user?.role != null
        ? AssignableUserRoles.labelForApiValue(user!.role)
        : '-';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Stock Manager'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Paramètres',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: dashboard.isLoading
          ? const LoadingView(message: 'Chargement du tableau de bord...')
          : dashboard.errorMessage != null
              ? ErrorView(
                  message: dashboard.errorMessage!,
                  onRetry: () => dashboard.loadSummary(),
                )
              : RefreshIndicator(
                  onRefresh: dashboard.loadSummary,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final contentWidth = constraints.maxWidth
                          .clamp(0.0, AppSpacing.maxContentWidth)
                          .toDouble();
                      final statCols = _statColumns(contentWidth);

                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpacing.pagePadding),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: contentWidth),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHeader(context, fullName, roleLabel),
                                if (dashboard.summary != null) ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  _buildStatsGrid(context, dashboard, statCols),
                                ],
                                SectionHeader(
                                  title: 'Gestion',
                                  subtitle: 'Catalogue, entrepôts et administration',
                                ),
                                _buildNavTile(
                                  title: 'Produits',
                                  description: 'Catalogue et fiches produits',
                                  icon: Icons.inventory_2_outlined,
                                  color: AppColors.statBlue,
                                  onTap: () => context.push('/products'),
                                ),
                                if (DashboardNavigation.showCategories(permissions))
                                  _buildNavTile(
                                    title: 'Catégories',
                                    description: 'Organisation du catalogue',
                                    icon: Icons.category_outlined,
                                    color: AppColors.statPurple,
                                    onTap: () => context.push('/categories'),
                                  ),
                                if (DashboardNavigation.showWarehouses(permissions))
                                  _buildNavTile(
                                    title: 'Entrepôts',
                                    description: 'Sites de stockage',
                                    icon: Icons.store_outlined,
                                    color: AppColors.statTeal,
                                    onTap: () => context.push('/warehouses'),
                                  ),
                                if (DashboardNavigation.showUsers(permissions))
                                  _buildNavTile(
                                    title: 'Utilisateurs',
                                    description: 'Gestion des comptes et rôles',
                                    icon: Icons.people_outline,
                                    color: AppColors.primary,
                                    onTap: () => context.push('/users'),
                                  ),
                                const SectionHeader(
                                  title: 'Mouvements',
                                  subtitle: 'Entrées, sorties et ajustements',
                                ),
                                if (DashboardNavigation.showMovementIn(permissions))
                                  _buildNavTile(
                                    title: 'Entrée',
                                    description: 'Réception de marchandises',
                                    icon: Icons.add_shopping_cart_rounded,
                                    color: AppColors.success,
                                    onTap: () => context.push('/movements/in'),
                                  ),
                                if (DashboardNavigation.showMovementOut(permissions))
                                  _buildNavTile(
                                    title: 'Sortie',
                                    description: 'Expédition ou consommation',
                                    icon: Icons.remove_shopping_cart_rounded,
                                    color: AppColors.statOrange,
                                    onTap: () => context.push('/movements/out'),
                                  ),
                                if (DashboardNavigation.showMovementTransfer(permissions))
                                  _buildNavTile(
                                    title: 'Transfert',
                                    description: 'Déplacement entre entrepôts',
                                    icon: Icons.swap_horiz_rounded,
                                    color: AppColors.secondary,
                                    onTap: () => context.push('/movements/transfer'),
                                  ),
                                if (DashboardNavigation.showMovementAdjustment(permissions))
                                  _buildNavTile(
                                    title: 'Ajustement',
                                    description: 'Correction d\'inventaire',
                                    icon: Icons.tune_rounded,
                                    color: AppColors.primary,
                                    onTap: () => context.push('/movements/adjustment'),
                                  ),
                                _buildNavTile(
                                  title: 'Historique des mouvements',
                                  description: 'Journal des opérations',
                                  icon: Icons.history_rounded,
                                  color: AppColors.textSecondary,
                                  onTap: () => context.push('/movements/history'),
                                ),
                                const SectionHeader(
                                  title: 'Suivi intelligent',
                                  subtitle: 'Stocks, alertes et prévisions',
                                ),
                                _buildNavTile(
                                  title: 'Stocks',
                                  description: 'Niveaux par entrepôt',
                                  icon: Icons.warehouse_outlined,
                                  color: AppColors.statTeal,
                                  onTap: () => context.push('/stocks'),
                                ),
                                if (DashboardNavigation.showScanner(permissions))
                                  _buildNavTile(
                                    title: 'Scanner code-barres',
                                    description: 'Recherche rapide de produit',
                                    icon: Icons.qr_code_scanner_rounded,
                                    color: AppColors.primary,
                                    onTap: () => context.push('/scanner/barcode'),
                                  ),
                                _buildNavTile(
                                  title: 'Alertes',
                                  description: 'Notifications stock bas',
                                  icon: Icons.notifications_outlined,
                                  color: AppColors.statRed,
                                  onTap: () => context.push('/alerts'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildHeader(BuildContext context, String fullName, String roleLabel) {
    return AppCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 28),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  fullName.isEmpty ? 'Utilisateur' : fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                StatusBadge(label: roleLabel),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Déconnexion'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    BuildContext context,
    DashboardProvider dashboard,
    int columns,
  ) {
    final summary = dashboard.summary!;
    final stats = [
      (
        'Produits',
        '${summary.totalProducts}',
        Icons.inventory_2_outlined,
        AppColors.statBlue,
      ),
      (
        'Stocks faibles',
        '${summary.lowStocks}',
        Icons.warning_amber_rounded,
        AppColors.statOrange,
      ),
      (
        'Alertes non lues',
        '${summary.unreadAlerts}',
        Icons.notifications_active_outlined,
        AppColors.statRed,
      ),
      (
        'Entrepôts',
        '${summary.totalWarehouses}',
        Icons.store_outlined,
        AppColors.statTeal,
      ),
      (
        'Catégories',
        '${summary.totalCategories}',
        Icons.category_outlined,
        AppColors.statPurple,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: columns == 1 ? 2.8 : 1.5,
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final (title, value, icon, color) = stats[index];
        return DashboardStatCard(
          title: title,
          value: value,
          icon: icon,
          accentColor: color,
        );
      },
    );
  }

  Widget _buildNavTile({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: NavigationTile(
        title: title,
        description: description,
        icon: icon,
        iconColor: color,
        onTap: onTap,
      ),
    );
  }
}
