import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../models/stock_model.dart';
import '../../models/warehouse_model.dart';
import '../../services/stock_service.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class StockWarehouseListScreen extends StatefulWidget {
  const StockWarehouseListScreen({super.key});

  @override
  State<StockWarehouseListScreen> createState() => _StockWarehouseListScreenState();
}

class _StockWarehouseListScreenState extends State<StockWarehouseListScreen> {
  final WarehouseService _warehouseService = WarehouseService();
  final StockService _stockService = StockService();

  bool _loading = true;
  String? _error;
  List<WarehouseModel> _warehouses = [];
  Map<int, _WarehouseStockSummary> _summaries = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _warehouseService.getWarehouses(),
        _stockService.getStocks(),
      ]);
      final warehouses = results[0] as List<WarehouseModel>;
      final stocks = results[1] as List<StockModel>;

      final summaries = <int, _WarehouseStockSummary>{};
      for (final w in warehouses) {
        summaries[w.id] = _WarehouseStockSummary.empty();
      }
      for (final s in stocks) {
        final summary = summaries[s.warehouseId] ?? _WarehouseStockSummary.empty();
        summaries[s.warehouseId] = summary.addStock(s);
      }

      if (!mounted) return;
      setState(() {
        _warehouses = warehouses;
        _summaries = summaries;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger les entrepôts';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stocks par entrepôt'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historique',
            onPressed: () => context.push('/movements/history'),
          ),
        ],
      ),
      body: _loading
          ? const LoadingView(message: 'Chargement...')
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _warehouses.isEmpty
                  ? const EmptyView(
                      message: 'Aucun entrepôt disponible.',
                      icon: Icons.store_outlined,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        itemCount: _warehouses.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final warehouse = _warehouses[index];
                          final summary =
                              _summaries[warehouse.id] ?? _WarehouseStockSummary.empty();

                          return ListItemCard(
                            title: warehouse.name,
                            subtitle: [
                              if (warehouse.location != null &&
                                  warehouse.location!.isNotEmpty)
                                warehouse.location,
                              '${summary.productCount} produit(s)',
                            ].whereType<String>().join(' • '),
                            leadingIcon: Icons.store_outlined,
                            leadingColor: AppColors.statTeal,
                            trailing: StatusBadge(
                              label: summary.statusLabel,
                              variant: summary.statusVariant,
                            ),
                            onTap: () => context.push('/stocks/warehouse/${warehouse.id}'),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _WarehouseStockSummary {
  final int productCount;
  final int lowStockCount;
  final int outOfStockCount;

  const _WarehouseStockSummary({
    required this.productCount,
    required this.lowStockCount,
    required this.outOfStockCount,
  });

  factory _WarehouseStockSummary.empty() => const _WarehouseStockSummary(
        productCount: 0,
        lowStockCount: 0,
        outOfStockCount: 0,
      );

  _WarehouseStockSummary addStock(StockModel stock) {
    if (stock.quantity <= 0) {
      return _WarehouseStockSummary(
        productCount: productCount,
        lowStockCount: lowStockCount,
        outOfStockCount: outOfStockCount + 1,
      );
    }
    return _WarehouseStockSummary(
      productCount: productCount + 1,
      lowStockCount: lowStockCount + (stock.lowStock ? 1 : 0),
      outOfStockCount: outOfStockCount,
    );
  }

  String get statusLabel {
    if (outOfStockCount > 0) return 'Ruptures';
    if (lowStockCount > 0) return 'Stock faible';
    if (productCount == 0) return 'Vide';
    return 'OK';
  }

  StatusBadgeVariant get statusVariant {
    if (outOfStockCount > 0) return StatusBadgeVariant.danger;
    if (lowStockCount > 0) return StatusBadgeVariant.warning;
    if (productCount == 0) return StatusBadgeVariant.neutral;
    return StatusBadgeVariant.success;
  }
}
