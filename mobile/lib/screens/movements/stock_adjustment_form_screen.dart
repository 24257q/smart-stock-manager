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

class StockAdjustmentFormScreen extends StatefulWidget {
  const StockAdjustmentFormScreen({super.key});

  @override
  State<StockAdjustmentFormScreen> createState() => _StockAdjustmentFormScreenState();
}

class _StockAdjustmentFormScreenState extends State<StockAdjustmentFormScreen> {
  final OfflineAwareMovementService _movementService = OfflineAwareMovementService();
  final ProductService _productService = ProductService();
  final WarehouseService _warehouseService = WarehouseService();

  final _newQuantityController = TextEditingController();
  final _reasonController = TextEditingController(text: 'Correction inventaire');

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
  String? _newQuantityError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _newQuantityController.dispose();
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

      final qtyText = _newQuantityController.text.trim();
      if (qtyText.isEmpty) {
        _newQuantityError = 'La quantité est requise';
      } else {
        final qty = int.tryParse(qtyText);
        if (qty == null) {
          _newQuantityError = 'Veuillez saisir un nombre valide';
        } else if (qty < 0) {
          _newQuantityError = 'La quantité doit être supérieure ou égale à 0';
        } else {
          _newQuantityError = null;
        }
      }
    });

    return _productError == null && _warehouseError == null && _newQuantityError == null;
  }

  Future<void> _submitForm() async {
    if (!_validateForm()) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final newQuantity = int.parse(_newQuantityController.text.trim());

      final result = await _movementService.createAdjustmentMovement(
        productId: _selectedProduct!.id,
        warehouseId: _selectedWarehouse!.id,
        newQuantity: newQuantity,
        reason: _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.queued
              ? 'Hors ligne : ajustement en file d\'attente (sync automatique)'
              : 'Ajustement de stock enregistré avec succès'),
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
      appBar: AppBar(title: const Text('Ajustement de stock')),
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
                              "Aucun produit disponible. Créez un produit avant d'ajuster le stock.",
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
                                  "Aucun entrepôt disponible. Créez un entrepôt avant d'ajuster le stock.",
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
                                  labelText: 'Entrepôt *',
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
                                controller: _newQuantityController,
                                label: 'Nouvelle quantité *',
                                keyboardType: TextInputType.number,
                                errorText: _newQuantityError,
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                controller: _reasonController,
                                label: 'Raison',
                              ),
                              const SizedBox(height: 24),
                              AppButton(
                                label: 'Enregistrer l\'ajustement',
                                isLoading: _isSaving,
                                onPressed: _submitForm,
                                expanded: true,
                              ),
                            ],
                          ),
    );
  }
}
