import 'package:flutter/material.dart';

import '../../core/offline/sync_service.dart';
import '../../core/network/api_exception.dart';
import '../../models/product_model.dart';
import '../../models/warehouse_model.dart';
import '../../services/product_service.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/error_view.dart';
import '../../widgets/form_screen_layout.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_view.dart';

class StockInFormScreen extends StatefulWidget {
  const StockInFormScreen({super.key});

  @override
  State<StockInFormScreen> createState() => _StockInFormScreenState();
}

class _StockInFormScreenState extends State<StockInFormScreen> {
  final OfflineAwareMovementService _movementService = OfflineAwareMovementService();
  final ProductService _productService = ProductService();
  final WarehouseService _warehouseService = WarehouseService();

  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController(text: 'Entrée de stock');

  List<ProductModel> _products = [];
  List<WarehouseModel> _warehouses = [];

  ProductModel? _selectedProduct;
  WarehouseModel? _selectedWarehouse;

  bool _isLoadingData = true;
  String? _dataError;

  bool _isSaving = false;
  String? _saveError;

  String? _productError;
  String? _warehouseError;
  String? _quantityError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoadingData = true;
      _dataError = null;
    });

    try {
      final results = await Future.wait([
        _productService.getProducts(),
        _warehouseService.getWarehouses(),
      ]);

      setState(() {
        _products = results[0] as List<ProductModel>;
        _warehouses = results[1] as List<WarehouseModel>;
        _isLoadingData = false;
      });
    } catch (_) {
      setState(() {
        _dataError = 'Erreur lors du chargement des données';
        _isLoadingData = false;
      });
    }
  }

  bool _validateForm() {
    setState(() {
      _productError = _selectedProduct == null ? 'Veuillez sélectionner un produit' : null;
      _warehouseError = _selectedWarehouse == null ? 'Veuillez sélectionner un entrepôt' : null;

      final qtyText = _quantityController.text.trim();
      if (qtyText.isEmpty) {
        _quantityError = 'La quantité est requise';
      } else {
        final qty = int.tryParse(qtyText);
        if (qty == null) {
          _quantityError = 'Veuillez saisir un nombre valide';
        } else if (qty <= 0) {
          _quantityError = 'La quantité doit être supérieure à 0';
        } else {
          _quantityError = null;
        }
      }
    });

    return _productError == null && _warehouseError == null && _quantityError == null;
  }

  Future<void> _submitForm() async {
    if (!_validateForm()) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final quantity = int.parse(_quantityController.text.trim());

      final result = await _movementService.createInMovement(
        productId: _selectedProduct!.id,
        destinationWarehouseId: _selectedWarehouse!.id,
        quantity: quantity,
        reason: _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.queued
              ? 'Hors ligne : entrée en file d\'attente (sync automatique)'
              : 'Entrée de stock enregistrée avec succès'),
        ),
      );

      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _saveError = e.message;
        _isSaving = false;
      });
    } catch (_) {
      setState(() {
        _saveError = 'Une erreur inattendue est survenue';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Entrée de stock')),
      body: _isLoadingData
          ? const LoadingView(message: 'Chargement des données...')
          : _dataError != null
              ? ErrorView(message: _dataError!, onRetry: _loadData)
              : _products.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text(
                              "Aucun produit disponible. Créez un produit avant d'ajouter du stock.",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _warehouses.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.store, size: 64, color: Colors.grey),
                                const SizedBox(height: 16),
                                const Text(
                                  "Aucun entrepôt disponible. Créez un entrepôt avant d'ajouter du stock.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        )
                      : FormScreenLayout(
                          children: [
                            if (_saveError != null) ...[
                              InfoBanner.error(message: _saveError!),
                              const SizedBox(height: 16),
                            ],
                              DropdownButtonFormField<ProductModel>(
                                initialValue: _selectedProduct,
                                decoration: InputDecoration(
                                  labelText: 'Produit *',
                                  border: const OutlineInputBorder(),
                                  errorText: _productError,
                                ),
                                items: _products.map((product) {
                                  return DropdownMenuItem<ProductModel>(
                                    value: product,
                                    child: Text('${product.name} (${product.reference ?? ''})'),
                                  );
                                }).toList(),
                                onChanged: _isSaving
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _selectedProduct = value;
                                          _productError = null;
                                        });
                                      },
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<WarehouseModel>(
                                initialValue: _selectedWarehouse,
                                decoration: InputDecoration(
                                  labelText: 'Entrepôt destination *',
                                  border: const OutlineInputBorder(),
                                  errorText: _warehouseError,
                                ),
                                items: _warehouses.map((warehouse) {
                                  return DropdownMenuItem<WarehouseModel>(
                                    value: warehouse,
                                    child: Text(warehouse.name),
                                  );
                                }).toList(),
                                onChanged: _isSaving
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _selectedWarehouse = value;
                                          _warehouseError = null;
                                        });
                                      },
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                controller: _quantityController,
                                label: 'Quantité *',
                                keyboardType: TextInputType.number,
                                errorText: _quantityError,
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                controller: _reasonController,
                                label: 'Raison',
                              ),
                              const SizedBox(height: 24),
                              AppButton(
                                label: 'Enregistrer l\'entrée',
                                isLoading: _isSaving,
                                onPressed: _submitForm,
                                expanded: true,
                              ),
                            ],
                          ),
    );
  }
}
