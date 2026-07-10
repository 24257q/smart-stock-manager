import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/stock_provider.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class StockListScreen extends StatefulWidget {
  const StockListScreen({super.key});

  @override
  State<StockListScreen> createState() => _StockListScreenState();
}

class _StockListScreenState extends State<StockListScreen> {
  StreamSubscription<String>? _realtimeSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StockProvider>().loadStocks();
      _realtimeSub = context.read<NotificationProvider>().onDataChanged.listen((_) {
        if (mounted) context.read<StockProvider>().loadStocks();
      });
    });
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  Future<void> _navigateAndLoadStock() async {
    final result = await context.push<bool>('/movements/in');
    if (result == true) {
      if (!mounted) return;
      context.read<StockProvider>().loadStocks();
    }
  }

  Future<void> _navigateAndLoadStockOut() async {
    final result = await context.push<bool>('/movements/out');
    if (result == true) {
      if (!mounted) return;
      context.read<StockProvider>().loadStocks();
    }
  }

  Future<void> _navigateAndLoadStockTransfer() async {
    final result = await context.push<bool>('/movements/transfer');
    if (result == true) {
      if (!mounted) return;
      context.read<StockProvider>().loadStocks();
    }
  }

  Future<void> _navigateAndLoadStockAdjustment() async {
    final result = await context.push<bool>('/movements/adjustment');
    if (result == true) {
      if (!mounted) return;
      context.read<StockProvider>().loadStocks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stockProvider = context.watch<StockProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stocks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historique des mouvements',
            onPressed: () => context.push('/movements/history'),
          ),
          if (auth.canAdjustStock)
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'Ajustement de stock',
              onPressed: _navigateAndLoadStockAdjustment,
            ),
          if (auth.canPerformStockMovements) ...[
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: 'Transfert de stock',
              onPressed: _navigateAndLoadStockTransfer,
            ),
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              tooltip: 'Sortie de stock',
              onPressed: _navigateAndLoadStockOut,
            ),
          ],
        ],
      ),
      body: stockProvider.isLoading
          ? const LoadingView()
          : stockProvider.errorMessage != null
              ? ErrorView(
                  message: stockProvider.errorMessage!,
                  onRetry: stockProvider.loadStocks,
                )
              : Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(Responsive.pagePadding(context)),
                      child: const InfoBanner(
                        message:
                            'Le stock est calculé par produit et par entrepôt à partir des mouvements.',
                      ),
                    ),
                    Expanded(
                      child: stockProvider.stocks.isEmpty
                          ? const EmptyView(
                              message: 'Aucun stock disponible.\nAjoutez une entrée de stock pour commencer.',
                              icon: Icons.warehouse_outlined,
                            )
                          : RefreshIndicator(
                              onRefresh: stockProvider.loadStocks,
                              child: ListView.separated(
                                padding: EdgeInsets.symmetric(
                                  horizontal: Responsive.pagePadding(context),
                                ),
                                itemCount: stockProvider.stocks.length,
                                separatorBuilder: (_, index) =>
                                    const SizedBox(height: AppSpacing.sm),
                                itemBuilder: (context, index) {
                                  final stock = stockProvider.stocks[index];
                                  return ListItemCard(
                                    title: stock.productName ??
                                        'Produit #${stock.productId}',
                                    subtitle:
                                        '${stock.warehouseName ?? 'Entrepôt #${stock.warehouseId}'} • Qté: ${stock.quantity}',
                                    leadingIcon: Icons.warehouse_outlined,
                                    trailing: stock.lowStock
                                        ? StatusBadge(
                                            label: stock.quantity == 0
                                                ? 'Rupture'
                                                : 'Faible',
                                            variant: stock.quantity == 0
                                                ? StatusBadgeVariant.danger
                                                : StatusBadgeVariant.warning,
                                          )
                                        : StatusBadge(
                                            label: 'OK',
                                            variant: StatusBadgeVariant.success,
                                          ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
      floatingActionButton: auth.canPerformStockMovements
          ? FloatingActionButton.extended(
              onPressed: _navigateAndLoadStock,
              label: const Text('Entrée de stock'),
              icon: const Icon(Icons.add),
            )
          : null,
    );
  }
}
