import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/product_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/product_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final ProductService _productService = ProductService();

  bool _isLoading = true;
  String? _errorMessage;
  List<ProductModel> _products = [];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final products = await _productService.getProducts();
      if (!mounted) return;
      setState(() {
        _products = products;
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
        _errorMessage = 'Impossible de charger les produits';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canManage = auth.canManageProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produits'),
        actions: [
          if (auth.canUseScanner)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: 'Scanner code-barres',
              onPressed: () async {
                await context.push('/scanner/barcode');
                _loadProducts();
              },
            ),
        ],
      ),
      body: _isLoading
          ? const LoadingView()
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadProducts)
              : _products.isEmpty
                  ? EmptyView(
                      message: 'Aucun produit disponible.',
                      buttonLabel:
                          canManage ? 'Ajouter un produit' : null,
                      onButtonPressed: canManage
                          ? () async {
                              final created =
                                  await context.push<bool>('/products/new');
                              if (created == true) {
                                _loadProducts();
                              }
                            }
                          : null,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadProducts,
                      child: ListView.separated(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        itemCount: _products.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final product = _products[index];
                          final subtitle = [
                            if (product.reference != null)
                              'Réf: ${product.reference}',
                            if (product.barcode != null)
                              'Code: ${product.barcode}',
                            if (product.price != null)
                              'Prix: ${product.price!.toStringAsFixed(2)}',
                          ].join(' • ');

                          return ListItemCard(
                            title: product.name,
                            subtitle: subtitle,
                            leadingIcon: Icons.inventory_2_outlined,
                            leadingColor: AppColors.statBlue,
                            animationIndex: index,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(
                                  label: product.active ? 'Actif' : 'Inactif',
                                  variant: product.active
                                      ? StatusBadgeVariant.success
                                      : StatusBadgeVariant.neutral,
                                ),
                                if (canManage) ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () async {
                                      final result = await context.push<bool>(
                                          '/products/${product.id}/edit');
                                      if (result == true) {
                                        _loadProducts();
                                      }
                                    },
                                  ),
                                ],
                              ],
                            ),
                            onTap: () async {
                              final result =
                                  await context.push<bool>('/products/${product.id}');
                              if (result == true) {
                                _loadProducts();
                              }
                            },
                          );
                        },
                      ),
                    ),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () async {
                final created = await context.push<bool>('/products/new');
                if (created == true) {
                  _loadProducts();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
