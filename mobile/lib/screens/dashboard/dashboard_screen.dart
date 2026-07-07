import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:provider/provider.dart';



import '../../core/auth/dashboard_navigation.dart';

import '../../core/auth/role_permissions.dart';

import '../../core/l10n/app_localizations.dart';

import '../../core/theme/app_colors.dart';

import '../../core/theme/app_spacing.dart';

import '../../providers/auth_provider.dart';

import '../../providers/dashboard_provider.dart';

import '../../providers/notification_provider.dart';

import '../../widgets/app_line_chart.dart';

import '../../widgets/dashboard_stat_card.dart';

import '../../widgets/error_view.dart';

import '../../widgets/loading_skeleton.dart';

import '../../widgets/navigation_tile.dart';

import '../../widgets/section_header.dart';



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

      context.read<NotificationProvider>().registerDashboardRefresh(

            () => context.read<DashboardProvider>().loadSummary(),

          );

    });

  }



  int _statColumns(double width) {

    if (width >= 900) return 4;

    if (width >= 600) return 3;

    return 2;

  }



  Widget _notificationActionIcon(int unreadCount) {

    const icon = Icon(Icons.notifications_active_outlined);

    if (unreadCount <= 0) return icon;

    return Badge(

      isLabelVisible: true,

      label: Text('$unreadCount'),

      child: icon,

    );

  }



  @override

  Widget build(BuildContext context) {

    final l10n = AppLocalizations.of(context);

    final auth = context.watch<AuthProvider>();

    final dashboard = context.watch<DashboardProvider>();

    final notifications = context.watch<NotificationProvider>();

    final user = auth.currentUser;

    final permissions = RolePermissions(user?.appRole);



    return Scaffold(

      appBar: AppBar(

        title: Text(l10n.appName),

        actions: [

          IconButton(

            icon: _notificationActionIcon(notifications.unreadCount),

            tooltip: l10n.notifications,

            onPressed: () => context.push('/notifications'),

          ),

          IconButton(

            icon: const Icon(Icons.settings_outlined),

            tooltip: l10n.settings,

            onPressed: () => context.push('/settings'),

          ),

        ],

      ),

      body: dashboard.isLoading

          ? const DashboardSkeleton()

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

                                if (dashboard.kpis != null) ...[

                                  _buildStatsGrid(

                                    context,

                                    dashboard,

                                    notifications.unreadCount,

                                    statCols,

                                  ),

                                  const SizedBox(height: AppSpacing.md),

                                  AppLineChart(

                                    points: dashboard.kpis!.demandTrendSeries,

                                    title: l10n.smartTracking,

                                  ),

                                ],

                                SectionHeader(

                                  title: l10n.management,

                                  subtitle: l10n.managementSubtitle,

                                ),

                                _buildNavTile(

                                  title: l10n.products,

                                  description: l10n.productsDesc,

                                  icon: Icons.inventory_2_outlined,

                                  color: AppColors.statBlue,

                                  onTap: () => context.push('/products'),

                                ),

                                if (DashboardNavigation.showCategories(permissions))

                                  _buildNavTile(

                                    title: l10n.categories,

                                    description: l10n.categoriesDesc,

                                    icon: Icons.category_outlined,

                                    color: AppColors.statPurple,

                                    onTap: () => context.push('/categories'),

                                  ),

                                if (DashboardNavigation.showWarehouses(permissions))

                                  _buildNavTile(

                                    title: l10n.warehouses,

                                    description: l10n.warehousesDesc,

                                    icon: Icons.store_outlined,

                                    color: AppColors.statTeal,

                                    onTap: () => context.push('/warehouses'),

                                  ),

                                if (DashboardNavigation.showWarehouses(permissions))

                                  _buildNavTile(

                                    title: l10n.warehouseIntelligence,

                                    description: l10n.warehouseIntelligenceDesc,

                                    icon: Icons.analytics_outlined,

                                    color: AppColors.statBlue,

                                    onTap: () => context.push('/warehouse-intelligence'),

                                  ),

                                if (DashboardNavigation.showUsers(permissions))

                                  _buildNavTile(

                                    title: l10n.users,

                                    description: l10n.usersDesc,

                                    icon: Icons.people_outline,

                                    color: AppColors.primary,

                                    onTap: () => context.push('/users'),

                                  ),

                                SectionHeader(

                                  title: l10n.movements,

                                  subtitle: l10n.movementsSubtitle,

                                ),

                                if (DashboardNavigation.showMovementIn(permissions))

                                  _buildNavTile(

                                    title: l10n.stockIn,

                                    description: l10n.stockInDesc,

                                    icon: Icons.add_shopping_cart_rounded,

                                    color: AppColors.success,

                                    onTap: () => context.push('/movements/in'),

                                  ),

                                if (DashboardNavigation.showMovementOut(permissions))

                                  _buildNavTile(

                                    title: l10n.stockOut,

                                    description: l10n.stockOutDesc,

                                    icon: Icons.remove_shopping_cart_rounded,

                                    color: AppColors.statOrange,

                                    onTap: () => context.push('/movements/out'),

                                  ),

                                if (DashboardNavigation.showMovementTransfer(permissions))

                                  _buildNavTile(

                                    title: l10n.transfer,

                                    description: l10n.transferDesc,

                                    icon: Icons.swap_horiz_rounded,

                                    color: AppColors.secondary,

                                    onTap: () => context.push('/movements/transfer'),

                                  ),

                                if (DashboardNavigation.showMovementAdjustment(permissions))

                                  _buildNavTile(

                                    title: l10n.adjustment,

                                    description: l10n.adjustmentDesc,

                                    icon: Icons.tune_rounded,

                                    color: AppColors.primary,

                                    onTap: () => context.push('/movements/adjustment'),

                                  ),

                                _buildNavTile(

                                  title: l10n.movementHistory,

                                  description: l10n.movementHistoryDesc,

                                  icon: Icons.history_rounded,

                                  color: AppColors.textSecondary,

                                  onTap: () => context.push('/movements/history'),

                                ),

                                SectionHeader(

                                  title: l10n.smartTracking,

                                  subtitle: l10n.smartTrackingSubtitle,

                                ),

                                _buildNavTile(

                                  title: l10n.stocks,

                                  description: l10n.stocksDesc,

                                  icon: Icons.warehouse_outlined,

                                  color: AppColors.statTeal,

                                  onTap: () => context.push('/stocks'),

                                ),

                                if (DashboardNavigation.showScanner(permissions))

                                  _buildNavTile(

                                    title: l10n.scanner,

                                    description: l10n.scannerDesc,

                                    icon: Icons.qr_code_scanner_rounded,

                                    color: AppColors.primary,

                                    onTap: () => context.push('/scanner/barcode'),

                                  ),

                                _buildNavTile(

                                  title: l10n.notificationCenter,

                                  description: l10n.notificationCenterDesc,

                                  icon: Icons.notifications_active_outlined,

                                  color: AppColors.statRed,

                                  onTap: () => context.push('/notifications'),

                                ),

                                _buildNavTile(

                                  title: l10n.auditLog,

                                  description: l10n.auditLogDesc,

                                  icon: Icons.fact_check_outlined,

                                  color: AppColors.textSecondary,

                                  onTap: () => context.push('/audit-logs'),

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



  Widget _buildStatsGrid(

    BuildContext context,

    DashboardProvider dashboard,

    int unreadCount,

    int columns,

  ) {

    final l10n = AppLocalizations.of(context);

    final k = dashboard.kpis!;

    final stats = [

      (l10n.statProducts, '${k.totalProducts}', Icons.inventory_2_outlined, AppColors.statBlue),

      (l10n.statLowStock, '${k.lowStockCount}', Icons.warning_amber_rounded, AppColors.statOrange),

      (l10n.statUnread, '$unreadCount', Icons.notifications_active_outlined, AppColors.statRed),

      ('Health', '${k.inventoryHealthScore.toStringAsFixed(0)}%', Icons.favorite_outline, AppColors.success),

      ('Value', '${k.inventoryValue.toStringAsFixed(0)}', Icons.payments_outlined, AppColors.statTeal),

      ('Reorder', '${k.productsToReorder}', Icons.shopping_cart_outlined, AppColors.statPurple),

      ('Stockouts', '${k.predictedStockouts}', Icons.report_gmailerrorred_outlined, AppColors.danger),

      ('Turnover', k.inventoryTurnover.toStringAsFixed(2), Icons.autorenew, AppColors.secondary),

      (l10n.statWarehouses, '${k.totalWarehouses}', Icons.store_outlined, AppColors.statTeal),

      (l10n.statCategories, '${k.totalCategories}', Icons.category_outlined, AppColors.statPurple),

    ];



    return Padding(

      padding: const EdgeInsets.only(bottom: AppSpacing.md),

      child: GridView.builder(

        shrinkWrap: true,

        physics: const NeverScrollableScrollPhysics(),

        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(

          crossAxisCount: columns,

          crossAxisSpacing: AppSpacing.sm,

          mainAxisSpacing: AppSpacing.sm,

          childAspectRatio: columns >= 4 ? 2.4 : 2.0,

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

      ),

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


