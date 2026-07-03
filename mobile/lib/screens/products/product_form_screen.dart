import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/category_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/category_service.dart';
import '../../services/product_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/error_view.dart';
import '../../widgets/form_screen_layout.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_view.dart';

class ProductFormScreen extends StatefulWidget {
  final int? productId;
  final String? initialBarcode;

  const ProductFormScreen({super.key, this.productId, this.initialBarcode});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final ProductService _productService = ProductService();
  final CategoryService _categoryService = CategoryService();

  final _nameController = TextEditingController();
  final _referenceController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _priceController = TextEditingController();
  final _minThresholdController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedUnit = 'UNIT';

  List<CategoryModel> _categories = [];
  CategoryModel? _selectedCategory;
  bool _isLoading = true;
  String? _dataError;

  bool _isSaving = false;
  String? _saveError;

  String? _nameError;
  String? _referenceError;
  String? _categoryError;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    if (widget.productId == null && widget.initialBarcode != null) {
      _barcodeController.text = widget.initialBarcode!;
    }
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _referenceController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();
    _minThresholdController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _dataError = null;
    });

    try {
      final categories = await _categoryService.getCategories();
      _categories = categories;

      if (widget.productId != null) {
        final product = await _productService.getProductById(widget.productId!);
        _nameController.text = product.name;
        _referenceController.text = product.reference ?? '';
        _barcodeController.text = product.barcode ?? '';
        _priceController.text = product.price?.toString() ?? '';
        _minThresholdController.text = product.minThreshold?.toString() ?? '';
        _descriptionController.text = product.description ?? '';
        _selectedUnit = product.unit ?? 'UNIT';
        _active = product.active;

        final matching = _categories.where((c) => c.id == product.categoryId).toList();
        if (matching.isNotEmpty) {
          _selectedCategory = matching.first;
        }
      }

      setState(() {
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _dataError = 'Erreur lors du chargement des données';
        _isLoading = false;
      });
    }
  }

  bool _validateForm() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty ? 'Le nom est requis' : null;
      _referenceError = _referenceController.text.trim().isEmpty ? 'La référence est requise' : null;
      _categoryError = _selectedCategory == null ? 'Veuillez sélectionner une catégorie' : null;
    });

    return _nameError == null && _referenceError == null && _categoryError == null;
  }

  Future<void> _submitForm() async {
    if (!_validateForm()) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      final double? price = double.tryParse(_priceController.text.trim());
      final int? minThreshold = int.tryParse(_minThresholdController.text.trim());

      if (widget.productId != null) {
        await _productService.updateProduct(
          id: widget.productId!,
          categoryId: _selectedCategory!.id,
          name: _nameController.text.trim(),
          reference: _referenceController.text.trim(),
          barcode: _barcodeController.text.trim().isEmpty ? null : _barcodeController.text.trim(),
          price: price,
          minThreshold: minThreshold,
          unit: _selectedUnit,
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produit mis à jour avec succès')),
        );
      } else {
        await _productService.createProduct(
          categoryId: _selectedCategory!.id,
          name: _nameController.text.trim(),
          reference: _referenceController.text.trim(),
          barcode: _barcodeController.text.trim().isEmpty ? null : _barcodeController.text.trim(),
          price: price,
          minThreshold: minThreshold,
          unit: _selectedUnit,
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produit créé avec succès')),
        );
      }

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

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le produit'),
        content: const Text('Voulez-vous vraiment supprimer ce produit ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isSaving = true;
        _saveError = null;
      });

      try {
        await _productService.deleteProduct(widget.productId!);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produit supprimé avec succès')),
        );
        Navigator.of(context).pop('deleted');
      } on ApiException catch (e) {
        setState(() {
          _saveError = e.message;
          _isSaving = false;
        });
      } catch (_) {
        setState(() {
          _saveError = 'Impossible de supprimer le produit. Il est probablement utilisé dans des mouvements de stock.';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.productId != null;
    final canManageCategories =
        context.watch<AuthProvider>().canManageCategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Modifier le produit' : 'Ajouter un produit'),
        actions: isEdit
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: _isSaving ? null : _confirmDelete,
                ),
              ]
            : null,
      ),
      body: _isLoading
          ? const LoadingView(message: 'Chargement des données...')
          : _dataError != null
              ? ErrorView(message: _dataError!, onRetry: _loadData)
              : _categories.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.category_outlined, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text(
                              "Aucune catégorie disponible. Créez une catégorie avant d'ajouter un produit.",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: _loadData,
                              child: const Text('Recharger'),
                            ),
                            const SizedBox(height: 12),
                            if (canManageCategories)
                              OutlinedButton(
                                onPressed: () async {
                                  final created =
                                      await context.push<bool>('/categories/new');
                                  if (created == true) {
                                    _loadData();
                                  }
                                },
                                child: const Text('Créer une catégorie'),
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
                          AppTextField(
                            controller: _nameController,
                            label: 'Nom *',
                            errorText: _nameError,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _referenceController,
                            label: 'Référence interne *',
                            helperText: 'Ex: RIZ-25KG-001, PROD-0001 (Code interne de l\'entreprise)',
                            errorText: _referenceError,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<CategoryModel>(
                            initialValue: _selectedCategory,
                            decoration: InputDecoration(
                              labelText: 'Catégorie *',
                              border: const OutlineInputBorder(),
                              errorText: _categoryError,
                            ),
                            items: _categories.map((category) {
                              return DropdownMenuItem<CategoryModel>(
                                value: category,
                                child: Text(category.name),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _selectedCategory = value;
                                      _categoryError = null;
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _barcodeController,
                            label: 'Code-barres',
                            helperText: 'Optionnel. Vous pouvez saisir le numéro imprimé sous le code-barres.',
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _priceController,
                            label: 'Prix',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _minThresholdController,
                            label: 'Seuil minimum de stock',
                            helperText: 'Une alerte sera créée si le stock descend sous ce seuil.',
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedUnit,
                            decoration: const InputDecoration(
                              labelText: 'Unité',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'UNIT', child: Text('UNIT')),
                              DropdownMenuItem(value: 'KG', child: Text('KG')),
                              DropdownMenuItem(value: 'L', child: Text('L')),
                              DropdownMenuItem(value: 'BOX', child: Text('BOX')),
                              DropdownMenuItem(value: 'PACK', child: Text('PACK')),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedUnit = value;
                                      });
                                    }
                                  },
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _descriptionController,
                            label: 'Description',
                          ),
                          const SizedBox(height: 16),
                          SwitchListTile(
                            title: const Text('Actif'),
                            value: _active,
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _active = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          const InfoBanner(
                            message:
                                'La quantité du stock est gérée via les mouvements de stock.',
                          ),
                          const SizedBox(height: 24),
                          AppButton(
                            label: isEdit ? 'Enregistrer les modifications' : 'Créer le produit',
                            isLoading: _isSaving,
                            onPressed: _submitForm,
                            expanded: true,
                          ),
                        ],
                      ),
    );
  }
}
