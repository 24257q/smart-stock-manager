import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/product_model.dart';
import '../../models/warehouse_model.dart';
import '../../services/product_service.dart';
import '../../services/stock_operation_service.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/error_view.dart';
import '../../widgets/form_screen_layout.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/multi_product_lines_editor.dart';

class StockOutFormScreen extends StatefulWidget {
  const StockOutFormScreen({super.key});

  @override
  State<StockOutFormScreen> createState() => _StockOutFormScreenState();
}

class _StockOutFormScreenState extends State<StockOutFormScreen> {
  final StockOperationService _operationService = StockOperationService();
  final ProductService _productService = ProductService();
  final WarehouseService _warehouseService = WarehouseService();

  final _reasonController = TextEditingController(text: 'Sortie de stock');
  final _clientNameController = TextEditingController();
  final _deliveryUrlController = TextEditingController();
  final List<ProductLineEntry> _lines = [ProductLineEntry()];

  List<ProductModel> _products = [];
  List<WarehouseModel> _warehouses = [];
  WarehouseModel? _selectedWarehouse;

  bool _deliveryRequired = false;
  bool _isLoadingData = true;
  String? _dataError;
  bool _isSaving = false;
  String? _saveError;
  bool _showLineErrors = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _clientNameController.dispose();
    _deliveryUrlController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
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

  Future<void> _submitForm() async {
    final lineError = validateProductLines(_lines);
    if (_selectedWarehouse == null || lineError != null) {
      setState(() {
        _showLineErrors = true;
        _saveError = lineError ?? 'Sélectionnez un entrepôt';
      });
      return;
    }
    if (_deliveryRequired) {
      if (_clientNameController.text.trim().isEmpty) {
        setState(() => _saveError = 'Nom du client requis pour la livraison');
        return;
      }
      if (_deliveryUrlController.text.trim().isEmpty) {
        setState(() => _saveError = 'URL Google Maps requise pour la livraison');
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final lines = parseProductLines(_lines);
      final reason =
          _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim();

      await _operationService.batchOut(
        sourceWarehouseId: _selectedWarehouse!.id,
        lines: lines,
        reason: reason,
        deliveryRequired: _deliveryRequired,
        clientName: _deliveryRequired ? _clientNameController.text.trim() : null,
        deliveryMapsUrl: _deliveryRequired ? _deliveryUrlController.text.trim() : null,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_deliveryRequired
              ? 'Livraison client créée — en attente d\'un transporteur'
              : 'Sortie de stock enregistrée (${lines.length} produit(s))'),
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
      appBar: AppBar(title: const Text('Sortie de stock')),
      body: _isLoadingData
          ? const LoadingView(message: 'Chargement...')
          : _dataError != null
              ? ErrorView(message: _dataError!, onRetry: _loadData)
              : FormScreenLayout(
                  children: [
                    if (_saveError != null) ...[
                      InfoBanner.error(message: _saveError!),
                      const SizedBox(height: 16),
                    ],
                    DropdownButtonFormField<WarehouseModel>(
                      initialValue: _selectedWarehouse,
                      decoration: const InputDecoration(
                        labelText: 'Entrepôt source *',
                        border: OutlineInputBorder(),
                      ),
                      items: _warehouses
                          .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
                          .toList(),
                      onChanged: _isSaving ? null : (v) => setState(() => _selectedWarehouse = v),
                    ),
                    const SizedBox(height: 16),
                    MultiProductLinesEditor(
                      products: _products,
                      lines: _lines,
                      enabled: !_isSaving,
                      showValidationErrors: _showLineErrors,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(controller: _reasonController, label: 'Raison'),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Livraison requise'),
                      subtitle: const Text(
                        'Le client ne vient pas à l\'entrepôt — un transporteur livrera',
                      ),
                      value: _deliveryRequired,
                      onChanged: _isSaving ? null : (v) => setState(() => _deliveryRequired = v),
                    ),
                    if (_deliveryRequired) ...[
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _clientNameController,
                        label: 'Nom du client *',
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _deliveryUrlController,
                        label: 'URL Google Maps du client *',
                        helperText: 'https://maps.google.com/...',
                      ),
                    ],
                    const SizedBox(height: 24),
                    AppButton(
                      label: _deliveryRequired ? 'Créer la livraison' : 'Enregistrer la sortie',
                      isLoading: _isSaving,
                      onPressed: _submitForm,
                      expanded: true,
                    ),
                  ],
                ),
    );
  }
}
