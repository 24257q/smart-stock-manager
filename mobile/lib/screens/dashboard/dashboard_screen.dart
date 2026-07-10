import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/dashboard_navigation.dart';
import '../../core/auth/role_permissions.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../models/inbox_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_line_chart.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/module_grid_tile.dart';
import '../../widgets/quick_action_chip.dart';
import '../../widgets/section_header.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _previousUnreadCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadSummary();
      final notifications = context.read<NotificationProvider>();
      notifications.registerDashboardRefresh(
        () => context.read<DashboardProvider>().loadSummary(),
      );
      final auth = context.read<AuthProvider>();
      if (auth.canViewAlerts) {
        notifications.ensureRealtimeConnected();
        notifications.refresh(silent: true);
      }
    });
  }

  int _statColumns(double width) => Responsive.statColumns(context);

  int _moduleColumns(double width) => Responsive.moduleColumns(context);

  Widget _notificationActionIcon(int unreadCount) {
    const icon = Icon(Icons.notifications_none_rounded);
    if (unreadCount <= 0) return icon;

    final shouldPulse = unreadCount > _previousUnreadCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _previousUnreadCount = unreadCount;
    });

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: shouldPulse ? 1.18 : 1),
      duration: const Duration(milliseconds: 400),
      curve: AppMotion.bounce,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Badge(
        isLabelVisible: true,
        label: AnimatedSwitcher(
          duration: AppMotion.fast,
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Text('$unreadCount', key: ValueKey(unreadCount)),
        ),
        child: icon,
      ),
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
      body: dashboard.isLoading
          ? const DashboardSkeleton()
          : dashboard.errorMessage != null
              ? ErrorView(
                  message: dashboard.errorMessage!,
                  onRetry: dashboard.loadSummary,
                )
              : RefreshIndicator(
                  onRefresh: dashboard.loadSummary,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverAppBar(
                        expandedHeight: Responsive.heroExpandedHeight(context),
                        pinned: true,
                        stretch: true,
                        backgroundColor: AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        actions: [
                          if (permissions.canViewAlerts)
                            IconButton(
                              icon: _notificationActionIcon(
                                  notifications.unreadCount),
                              tooltip: l10n.notifications,
                              onPressed: () => context.push('/notifications'),
                            ),
                          IconButton(
                            icon: const Icon(Icons.settings_outlined),
                            tooltip: l10n.settings,
                            onPressed: () => context.push('/settings'),
                          ),
                          const SizedBox(width: 8),
                        ],
                        flexibleSpace: FlexibleSpaceBar(
                          background: Container(
                            decoration: const BoxDecoration(
                              gradient: AppColors.heroGradient,
                            ),
                            child: SafeArea(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  Responsive.pagePadding(context),
                                  Responsive.isPhone(context) ? 48 : 56,
                                  Responsive.pagePadding(context),
                                  AppSpacing.sm,
                                ),
                                child: _buildHeroContent(context, user, dashboard),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        sliver: SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: AppSpacing.maxContentWidth,
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final width = constraints.maxWidth;
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (DashboardNavigation.showFullDashboard(
                                          permissions)) ...[
                                        _buildQuickActions(
                                            context, permissions, l10n),
                                        const SizedBox(height: AppSpacing.lg),
                                        if (dashboard.kpis != null) ...[
                                          _buildStatsGrid(
                                            context,
                                            dashboard,
                                            _statColumns(width),
                                          ),
                                          const SizedBox(height: AppSpacing.lg),
                                          _buildInsightsRow(
                                              context, dashboard, width, l10n),
                                        ],
                                      ],
                                      if (DashboardNavigation.showTransportTasks(
                                          permissions)) ...[
                                        SectionHeader(
                                          title: l10n.deliveriesSection,
                                          subtitle: l10n.deliveriesSectionSubtitle,
                                        ),
                                        _buildModuleGrid(
                                          context,
                                          width,
                                          [
                                            _ModuleItem(
                                              l10n.availableDeliveries,
                                              l10n.availableDeliveriesDesc,
                                              Icons.local_shipping_rounded,
                                              AppColors.secondary,
                                              () => context.push('/transports'),
                                            ),
                                          ],
                                        ),
                                      ],
                                      if (DashboardNavigation.showFullDashboard(
                                          permissions)) ...[
                                        _buildModuleSection(
                                          context,
                                          width,
                                          l10n.management,
                                          l10n.managementSubtitle,
                                          _managementModules(permissions, l10n),
                                        ),
                                        _buildModuleSection(
                                          context,
                                          width,
                                          l10n.movements,
                                          l10n.movementsSubtitle,
                                          _movementModules(permissions, l10n),
                                        ),
                                        _buildModuleSection(
                                          context,
                                          width,
                                          l10n.smartTracking,
                                          l10n.smartTrackingSubtitle,
                                          _trackingModules(permissions, l10n),
                                        ),
                                        if (permissions.canViewAlerts)
                                          _buildRecentNotifications(
                                              context, notifications, l10n),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeroContent(
    BuildContext context,
    dynamic user,
    DashboardProvider dashboard,
  ) {
    final name = user?.firstName ?? 'Utilisateur';
    final company = user?.companyName ?? '';
    final k = dashboard.kpis;
    final health = k?.inventoryHealthScore ?? 0;
    final isPhone = Responsive.isPhone(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Bonjour, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (isPhone
                        ? Theme.of(context).textTheme.titleLarge
                        : Theme.of(context).textTheme.headlineMedium)
                    ?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (company.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  company,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                ),
              ],
            ],
          ),
        ),
        if (k != null) ...[
          const SizedBox(width: AppSpacing.sm),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: health / 100),
            duration: AppMotion.counter,
            curve: AppMotion.standard,
            builder: (context, value, _) =>
                _HealthRing(score: value, compact: isPhone),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    RolePermissions permissions,
    AppLocalizations l10n,
  ) {
    final actions = <Widget>[];
    void add(String label, IconData icon, Color color, String route) {
      actions.add(QuickActionChip(
        label: label,
        icon: icon,
        color: color,
        onTap: () => context.push(route),
      ));
      actions.add(const SizedBox(width: AppSpacing.sm));
    }

    if (DashboardNavigation.showMovementIn(permissions)) {
      add(l10n.stockIn, Icons.add_circle_outline_rounded, AppColors.success,
          '/movements/in');
    }
    if (DashboardNavigation.showMovementOut(permissions)) {
      add(l10n.stockOut, Icons.remove_circle_outline_rounded, AppColors.warning,
          '/movements/out');
    }
    if (DashboardNavigation.showMovementTransfer(permissions)) {
      add(l10n.transfer, Icons.swap_horiz_rounded, AppColors.secondary,
          '/movements/transfer');
    }
    if (DashboardNavigation.showScanner(permissions)) {
      add(l10n.scanner, Icons.qr_code_scanner_rounded, AppColors.primary,
          '/scanner/barcode');
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: actions,
      ),
    );
  }

  Widget _buildStatsGrid(
    BuildContext context,
    DashboardProvider dashboard,
    int columns,
  ) {
    final l10n = AppLocalizations.of(context);
    final k = dashboard.kpis!;
    final stats = [
      (l10n.statProducts, '${k.totalProducts}', Icons.inventory_2_outlined,
          AppColors.statBlue, null),
      (l10n.statLowStock, '${k.lowStockCount}', Icons.warning_amber_rounded,
          AppColors.statOrange, k.lowStockCount > 0 ? '!' : null),
      (l10n.statInventoryValue, k.inventoryValue.toStringAsFixed(0),
          Icons.payments_outlined, AppColors.statTeal, null),
      (l10n.statStockouts, '${k.outOfStockCount}',
          Icons.report_gmailerrorred_outlined, AppColors.danger,
          k.outOfStockCount > 0 ? '!' : null),
      (l10n.statWarehouses, '${k.totalWarehouses}', Icons.store_outlined,
          AppColors.statIndigo, null),
      (l10n.statCategories, '${k.totalCategories}', Icons.category_outlined,
          AppColors.statPurple, null),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        childAspectRatio:
            Responsive.statAspectRatio(context, columns),
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final (title, value, icon, color, trend) = stats[index];
        return DashboardStatCard(
          title: title,
          value: value,
          icon: icon,
          accentColor: color,
          animationIndex: index,
          trendLabel: trend,
        );
      },
    );
  }

  Widget _buildInsightsRow(
    BuildContext context,
    DashboardProvider dashboard,
    double width,
    AppLocalizations l10n,
  ) {
    final k = dashboard.kpis!;
    final chart = AppLineChart(
      points: k.demandTrendSeries,
      title: l10n.smartTracking,
      subtitle: l10n.smartTrackingSubtitle,
    );

    final metrics = _buildRedistributionMetrics(context, dashboard, l10n);

    if (width >= AppSpacing.desktopBreakpoint) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: chart),
          const SizedBox(width: AppSpacing.md),
          Expanded(flex: 2, child: metrics),
        ],
      );
    }

    return Column(
      children: [
        chart,
        const SizedBox(height: AppSpacing.md),
        metrics,
      ],
    );
  }

  Widget _buildRedistributionMetrics(
    BuildContext context,
    DashboardProvider dashboard,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final suggestions = dashboard.redistributionSuggestions;
    final totalUnits = suggestions.fold<int>(
      0,
      (sum, s) => sum + s.suggestedQuantity,
    );
    final productCount =
        suggestions.map((s) => s.productId).toSet().length;
    final warehouseIds = <int>{};
    for (final s in suggestions) {
      warehouseIds.add(s.fromWarehouseId);
      warehouseIds.add(s.toWarehouseId);
    }

    final items = [
      (
        l10n.redistributionSuggestions,
        '${suggestions.length}',
        AppColors.statIndigo,
      ),
      (l10n.redistributionUnits, '$totalUnits', AppColors.statTeal),
      (l10n.redistributionProducts, '$productCount', AppColors.statBlue),
      (
        l10n.redistributionWarehouses,
        '${warehouseIds.length}',
        AppColors.statPurple,
      ),
    ];

    return AppCard(
      padding: EdgeInsets.all(
        Responsive.isPhone(context) ? AppSpacing.md : AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.redistributionTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          ...items.map((entry) {
            final (label, value, color) = entry;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildModuleSection(
    BuildContext context,
    double width,
    String title,
    String subtitle,
    List<_ModuleItem> modules,
  ) {
    if (modules.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title, subtitle: subtitle),
        _buildModuleGrid(context, width, modules),
      ],
    );
  }

  Widget _buildModuleGrid(
    BuildContext context,
    double width,
    List<_ModuleItem> modules,
  ) {
    final cols = _moduleColumns(width);

    if (cols == 1) {
      return Column(
        children: [
          for (var i = 0; i < modules.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ModuleGridTile(
                title: modules[i].title,
                description: modules[i].description,
                icon: modules[i].icon,
                color: modules[i].color,
                onTap: modules[i].onTap,
                animationIndex: i,
              ),
            ),
        ],
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: Responsive.moduleAspectRatio(context, cols),
      ),
      itemCount: modules.length,
      itemBuilder: (context, index) {
        final m = modules[index];
        return ModuleGridTile(
          title: m.title,
          description: m.description,
          icon: m.icon,
          color: m.color,
          onTap: m.onTap,
          animationIndex: index,
        );
      },
    );
  }

  Widget _buildRecentNotifications(
    BuildContext context,
    NotificationProvider notifications,
    AppLocalizations l10n,
  ) {
    final items = notifications.items.take(3).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.notificationCenter,
          subtitle: l10n.notificationCenterDesc,
          trailing: TextButton(
            onPressed: () => context.push('/notifications'),
            child: Text(l10n.filterAll),
          ),
        ),
        ...items.asMap().entries.map((e) {
          final item = e.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              onTap: () => context.push('/notifications'),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    _iconForCategory(item.category),
                    color: item.read
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight:
                                item.read ? FontWeight.normal : FontWeight.w700,
                          ),
                        ),
                        Text(
                          item.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (!item.read)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  List<_ModuleItem> _managementModules(
      RolePermissions p, AppLocalizations l10n) {
    return [
      if (DashboardNavigation.showProducts(p))
        _ModuleItem(l10n.products, l10n.productsDesc,
            Icons.inventory_2_outlined, AppColors.statBlue,
            () => context.push('/products')),
      if (DashboardNavigation.showCategories(p))
        _ModuleItem(l10n.categories, l10n.categoriesDesc,
            Icons.category_outlined, AppColors.statPurple,
            () => context.push('/categories')),
      if (DashboardNavigation.showWarehouses(p))
        _ModuleItem(l10n.warehouses, l10n.warehousesDesc,
            Icons.store_outlined, AppColors.statTeal,
            () => context.push('/warehouses')),
      if (DashboardNavigation.showWarehouseIntelligence(p))
        _ModuleItem(l10n.warehouseIntelligence, l10n.warehouseIntelligenceDesc,
            Icons.analytics_outlined, AppColors.statIndigo,
            () => context.push('/warehouse-intelligence')),
      if (DashboardNavigation.showUsers(p))
        _ModuleItem(l10n.users, l10n.usersDesc, Icons.people_outline,
            AppColors.primary, () => context.push('/users')),
    ];
  }

  List<_ModuleItem> _movementModules(RolePermissions p, AppLocalizations l10n) {
    return [
      if (DashboardNavigation.showMovementIn(p))
        _ModuleItem(l10n.stockIn, l10n.stockInDesc,
            Icons.add_shopping_cart_rounded, AppColors.success,
            () => context.push('/movements/in')),
      if (DashboardNavigation.showMovementOut(p))
        _ModuleItem(l10n.stockOut, l10n.stockOutDesc,
            Icons.remove_shopping_cart_rounded, AppColors.warning,
            () => context.push('/movements/out')),
      if (DashboardNavigation.showMovementTransfer(p))
        _ModuleItem(l10n.transfer, l10n.transferDesc,
            Icons.swap_horiz_rounded, AppColors.secondary,
            () => context.push('/movements/transfer')),
      if (DashboardNavigation.showMovementAdjustment(p))
        _ModuleItem(l10n.adjustment, l10n.adjustmentDesc, Icons.tune_rounded,
            AppColors.primary, () => context.push('/movements/adjustment')),
      _ModuleItem(l10n.movementHistory, l10n.movementHistoryDesc,
          Icons.history_rounded, AppColors.textSecondary,
          () => context.push('/movements/history')),
    ];
  }

  List<_ModuleItem> _trackingModules(RolePermissions p, AppLocalizations l10n) {
    return [
      _ModuleItem(l10n.stocks, l10n.stocksDesc, Icons.warehouse_outlined,
          AppColors.statTeal, () => context.push('/stocks')),
      if (DashboardNavigation.showScanner(p))
        _ModuleItem(l10n.scanner, l10n.scannerDesc,
            Icons.qr_code_scanner_rounded, AppColors.primary,
            () => context.push('/scanner/barcode')),
      if (DashboardNavigation.showAuditLogs(p))
        _ModuleItem(l10n.auditLog, l10n.auditLogDesc,
            Icons.fact_check_outlined, AppColors.textSecondary,
            () => context.push('/audit-logs')),
    ];
  }

  IconData _iconForCategory(InboxCategory category) {
    switch (category) {
      case InboxCategory.alert:
        return Icons.warning_amber_rounded;
      case InboxCategory.stockMovement:
        return Icons.swap_horiz_rounded;
      case InboxCategory.redistribution:
        return Icons.compare_arrows_rounded;
      case InboxCategory.system:
        return Icons.notifications_rounded;
    }
  }
}

class _ModuleItem {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  _ModuleItem(this.title, this.description, this.icon, this.color, this.onTap);
}

class _HealthRing extends StatelessWidget {
  final double score;
  final bool compact;

  const _HealthRing({required this.score, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final pct = (score * 100).round();
    final size = compact ? 56.0 : 72.0;
    final stroke = compact ? 5.0 : 6.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: score,
              strokeWidth: stroke,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              color: Colors.white,
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$pct%',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 13 : 16,
                ),
              ),
              if (!compact)
                Text(
                  'Santé',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 10,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
