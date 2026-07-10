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



class StockTransferFormScreen extends StatefulWidget {

  final int? prefilledSourceWarehouseId;

  final int? prefilledDestinationWarehouseId;

  final int? prefilledProductId;

  final int? prefilledQuantity;



  const StockTransferFormScreen({

    super.key,

    this.prefilledSourceWarehouseId,

    this.prefilledDestinationWarehouseId,

    this.prefilledProductId,

    this.prefilledQuantity,

  });



  @override

  State<StockTransferFormScreen> createState() => _StockTransferFormScreenState();

}



class _StockTransferFormScreenState extends State<StockTransferFormScreen> {

  final StockOperationService _operationService = StockOperationService();

  final ProductService _productService = ProductService();

  final WarehouseService _warehouseService = WarehouseService();



  final _reasonController = TextEditingController(text: 'Transfert de stock');

  final List<ProductLineEntry> _lines = [ProductLineEntry()];



  List<ProductModel> _products = [];

  List<WarehouseModel> _warehouses = [];



  WarehouseModel? _selectedSourceWarehouse;

  WarehouseModel? _selectedDestinationWarehouse;



  bool _requestTransport = true;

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



      final products = results[0] as List<ProductModel>;

      final warehouses = results[1] as List<WarehouseModel>;



      WarehouseModel? source;

      WarehouseModel? dest;

      ProductModel? product;



      if (widget.prefilledSourceWarehouseId != null) {

        source = warehouses.cast<WarehouseModel?>().firstWhere(

              (w) => w?.id == widget.prefilledSourceWarehouseId,

              orElse: () => null,

            );

      }

      if (widget.prefilledDestinationWarehouseId != null) {

        dest = warehouses.cast<WarehouseModel?>().firstWhere(

              (w) => w?.id == widget.prefilledDestinationWarehouseId,

              orElse: () => null,

            );

      }

      if (widget.prefilledProductId != null) {

        product = products.cast<ProductModel?>().firstWhere(

              (p) => p?.id == widget.prefilledProductId,

              orElse: () => null,

            );

      }



      if (product != null) {

        _lines[0].product = product;

        if (widget.prefilledQuantity != null) {

          _lines[0].quantityController.text = '${widget.prefilledQuantity}';

        }

      }



      setState(() {

        _products = products;

        _warehouses = warehouses;

        _selectedSourceWarehouse = source;

        _selectedDestinationWarehouse = dest;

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

    if (_selectedSourceWarehouse == null ||

        _selectedDestinationWarehouse == null ||

        _selectedSourceWarehouse!.id == _selectedDestinationWarehouse!.id ||

        lineError != null) {

      setState(() {
        _showLineErrors = true;
        _saveError = lineError ?? 'Vérifiez les entrepôts et les produits';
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



      await _operationService.batchTransfer(

        sourceWarehouseId: _selectedSourceWarehouse!.id,

        destinationWarehouseId: _selectedDestinationWarehouse!.id,

        lines: lines,

        reason: reason,

        requestTransport: _requestTransport,

      );



      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(

          content: Text(_requestTransport

              ? 'Demande de transport créée (${lines.length} produit(s))'

              : 'Transfert enregistré (${lines.length} produit(s))'),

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

      appBar: AppBar(title: const Text('Transfert de stock')),

      body: _isLoadingData

          ? const LoadingView(message: 'Chargement des données...')

          : _dataError != null

              ? ErrorView(message: _dataError!, onRetry: _loadData)

              : _products.isEmpty || _warehouses.length < 2

                  ? const Center(child: Text('Produits ou entrepôts insuffisants'))

                  : FormScreenLayout(

                      children: [

                        if (_saveError != null) ...[

                          InfoBanner.error(message: _saveError!),

                          const SizedBox(height: 16),

                        ],

                        DropdownButtonFormField<WarehouseModel>(

                          initialValue: _selectedSourceWarehouse,

                          decoration: const InputDecoration(

                            labelText: 'Entrepôt source *',

                            border: OutlineInputBorder(),

                          ),

                          items: _warehouses

                              .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))

                              .toList(),

                          onChanged: _isSaving

                              ? null

                              : (v) => setState(() => _selectedSourceWarehouse = v),

                        ),

                        const SizedBox(height: 16),

                        DropdownButtonFormField<WarehouseModel>(

                          initialValue: _selectedDestinationWarehouse,

                          decoration: const InputDecoration(

                            labelText: 'Entrepôt destination *',

                            border: OutlineInputBorder(),

                          ),

                          items: _warehouses

                              .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))

                              .toList(),

                          onChanged: _isSaving

                              ? null

                              : (v) => setState(() => _selectedDestinationWarehouse = v),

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

                          title: const Text('Demander un transporteur'),

                          subtitle: const Text(

                            'Le stock sera déplacé lorsque le transporteur confirmera la livraison',

                          ),

                          value: _requestTransport,

                          onChanged: _isSaving ? null : (v) => setState(() => _requestTransport = v),

                        ),

                        const SizedBox(height: 24),

                        AppButton(

                          label: _requestTransport

                              ? 'Créer la demande de transport'

                              : 'Enregistrer le transfert',

                          isLoading: _isSaving,

                          onPressed: _submitForm,

                          expanded: true,

                        ),

                      ],

                    ),

    );

  }

}


