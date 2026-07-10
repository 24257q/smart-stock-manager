import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../models/stock_model.dart';
import '../../models/warehouse_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/stock_service.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class StockByWarehouseScreen extends StatefulWidget {
  final int warehouseId;

  const StockByWarehouseScreen({super.key, required this.warehouseId});

  @override
  State<StockByWarehouseScreen> createState() => _StockByWarehouseScreenState();
}

class _StockByWarehouseScreenState extends State<StockByWarehouseScreen> {
  final StockService _stockService = StockService();
  final WarehouseService _warehouseService = WarehouseService();

  bool _loading = true;
  String? _error;
  WarehouseModel? _warehouse;
  List<StockModel> _stocks = [];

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
        _warehouseService.getWarehouseById(widget.warehouseId),
        _stockService.getStocksByWarehouse(widget.warehouseId),
      ]);
      if (!mounted) return;
      setState(() {
        _warehouse = results[0] as WarehouseModel;
        _stocks = results[1] as List<StockModel>;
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
        _error = 'Impossible de charger le stock';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final warehouse = _warehouse;

    return Scaffold(
      appBar: AppBar(
        title: Text(warehouse?.name ?? 'Stock entrepôt'),
      ),
      body: _loading
          ? const LoadingView(message: 'Chargement...')
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _stocks.isEmpty
                  ? const EmptyView(
                      message: 'Aucun produit en stock dans cet entrepôt.',
                      icon: Icons.inventory_2_outlined,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        itemCount: _stocks.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final stock = _stocks[index];
                          return ListItemCard(
                            title: stock.productName ?? 'Produit #${stock.productId}',
                            subtitle: [
                              'Qté: ${stock.quantity}',
                              if (stock.minThreshold != null)
                                'Seuil min: ${stock.minThreshold}',
                              if (stock.barcode != null && stock.barcode!.isNotEmpty)
                                'Code: ${stock.barcode}',
                            ].join(' • '),
                            leadingIcon: Icons.inventory_2_outlined,
                            trailing: StatusBadge(
                              label: stock.quantity == 0
                                  ? 'Rupture'
                                  : stock.lowStock
                                      ? 'Faible'
                                      : 'OK',
                              variant: stock.quantity == 0
                                  ? StatusBadgeVariant.danger
                                  : stock.lowStock
                                      ? StatusBadgeVariant.warning
                                      : StatusBadgeVariant.success,
                            ),
                            onTap: auth.canManageProducts
                                ? () => context.push('/products/${stock.productId}')
                                : null,
                          );
                        },
                      ),
                    ),
    );
  }
}
