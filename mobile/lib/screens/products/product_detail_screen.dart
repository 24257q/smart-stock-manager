import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/forecast_model.dart';
import '../../models/product_model.dart';
import '../../models/stock_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/forecast_service.dart';
import '../../services/product_service.dart';
import '../../services/stock_service.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ProductService _productService = ProductService();
  final StockService _stockService = StockService();
  final ForecastService _forecastService = ForecastService();

  bool _isLoading = true;
  String? _errorMessage;
  ProductModel? _product;
  List<StockModel> _stocks = [];
  ForecastModel? _forecast;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final product = await _productService.getProductById(widget.productId);
      final stocks =
          await _stockService.getStocksByProduct(widget.productId);
      ForecastModel? forecast;
      try {
        forecast =
            await _forecastService.getProductForecast(widget.productId);
      } on ApiException {
        forecast = null;
      }

      if (!mounted) return;
      setState(() {
        _product = product;
        _stocks = stocks;
        _forecast = forecast;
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
        _errorMessage = 'Impossible de charger le produit';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthProvider>().canManageProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail produit'),
        actions: _product != null && canManage
            ? [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    final result =
                        await context.push('/products/${_product!.id}/edit');
                    if (!context.mounted) return;
                    if (result == 'deleted') {
                      Navigator.of(context).pop(true);
                    } else if (result == true) {
                      _loadData();
                    }
                  },
                ),
              ]
            : null,
      ),
      body: _isLoading
          ? const LoadingView()
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadData)
              : _product == null
                  ? const Center(child: Text('Produit introuvable'))
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _product!.name,
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  _InfoRow('Référence', _product!.reference),
                                  _InfoRow('Code-barres', _product!.barcode),
                                  _InfoRow('Catégorie', _product!.categoryName),
                                  _InfoRow(
                                    'Prix',
                                    _product!.price?.toStringAsFixed(2),
                                  ),
                                  _InfoRow('Unité', _product!.unit),
                                  _InfoRow(
                                    'Seuil minimum',
                                    _product!.minThreshold?.toString(),
                                  ),
                                  _InfoRow(
                                    'Statut',
                                    _product!.active ? 'Actif' : 'Inactif',
                                  ),
                                  if (_product!.description != null)
                                    _InfoRow(
                                      'Description',
                                      _product!.description,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Stocks par entrepôt',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          if (_stocks.isEmpty)
                            const Card(
                              child: ListTile(
                                title: Text('Aucun stock enregistré'),
                              ),
                            )
                          else
                            ..._stocks.map(
                              (stock) => Card(
                                child: ListTile(
                                  title: Text(stock.warehouseName ?? '-'),
                                  subtitle: Text(
                                    'Quantité: ${stock.quantity}'
                                    '${stock.minThreshold != null ? ' • Seuil: ${stock.minThreshold}' : ''}',
                                  ),
                                  trailing: stock.lowStock
                                      ? const Icon(
                                          Icons.warning,
                                          color: Colors.red,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          Text(
                            'Prévision',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: _forecast == null
                                  ? const Text(
                                      'Prévision non disponible',
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _InfoRow(
                                          'Stock actuel',
                                          '${_forecast!.currentStock}',
                                        ),
                                        _InfoRow(
                                          'Consommation/jour',
                                          _forecast!.averageDailyConsumption
                                              .toStringAsFixed(2),
                                        ),
                                        _InfoRow(
                                          'Jours restants estimés',
                                          _forecast!.estimatedDaysRemaining
                                              ?.toStringAsFixed(1),
                                        ),
                                        _InfoRow(
                                          'Quantité suggérée',
                                          '${_forecast!.suggestedOrderQuantity}',
                                        ),
                                        _InfoRow('Statut', _forecast!.status.label),
                                        if (_forecast!.message != null)
                                          _InfoRow(
                                            'Message',
                                            _forecast!.message,
                                          ),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => context.push('/products/${_product!.id}/forecast'),
                            icon: const Icon(Icons.trending_up),
                            label: const Text('Prévision du stock'),
                          ),
                        ],
                      ),
                    ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('$label : $value'),
    );
  }
}
