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

class StockInFormScreen extends StatefulWidget {
  const StockInFormScreen({super.key});

  @override
  State<StockInFormScreen> createState() => _StockInFormScreenState();
}

class _StockInFormScreenState extends State<StockInFormScreen> {
  final StockOperationService _operationService = StockOperationService();
  final ProductService _productService = ProductService();
  final WarehouseService _warehouseService = WarehouseService();

  final _reasonController = TextEditingController(text: 'Entrée de stock');
  final List<ProductLineEntry> _lines = [ProductLineEntry()];

  List<ProductModel> _products = [];
  List<WarehouseModel> _warehouses = [];
  WarehouseModel? _selectedWarehouse;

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

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final lines = parseProductLines(_lines);
      final reason =
          _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim();

      await _operationService.batchIn(
        destinationWarehouseId: _selectedWarehouse!.id,
        lines: lines,
        reason: reason,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Entrée enregistrée (${lines.length} produit(s))')),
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
                        labelText: 'Entrepôt destination *',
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
