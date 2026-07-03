import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../services/category_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/error_view.dart';

class CategoryFormScreen extends StatefulWidget {
  final int? categoryId;

  const CategoryFormScreen({super.key, this.categoryId});

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final CategoryService _categoryService = CategoryService();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _active = true;

  bool _isLoading = false;
  String? _loadError;

  bool _isSaving = false;
  String? _saveError;

  String? _nameError;

  @override
  void initState() {
    super.initState();
    if (widget.categoryId != null) {
      _loadCategory();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCategory() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final category = await _categoryService.getCategoryById(widget.categoryId!);
      setState(() {
        _nameController.text = category.name;
        _descriptionController.text = category.description ?? '';
        _active = category.active;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _loadError = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _loadError = 'Impossible de charger la catégorie';
        _isLoading = false;
      });
    }
  }

  bool _validateForm() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty ? 'Le nom est requis' : null;
    });

    return _nameError == null;
  }

  Future<void> _submitForm() async {
    if (!_validateForm()) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      if (widget.categoryId == null) {
        await _categoryService.createCategory(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );
      } else {
        await _categoryService.updateCategory(
          id: widget.categoryId!,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.categoryId == null
                ? 'Catégorie créée avec succès'
                : 'Catégorie modifiée avec succès',
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _saveError = e.message;
        _isSaving = false;
      });
    } catch (e) {
      setState(() {
        _saveError = 'Une erreur inattendue est survenue';
        _isSaving = false;
      });
    }
  }

  Future<void> _confirmDelete() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la catégorie'),
        content: const Text('Voulez-vous vraiment supprimer cette catégorie ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isSaving = true);
      try {
        await _categoryService.deleteCategory(widget.categoryId!);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catégorie supprimée avec succès')),
        );
        Navigator.of(context).pop(true);
      } on ApiException catch (e) {
        setState(() {
          _saveError = e.message;
          _isSaving = false;
        });
      } catch (e) {
        setState(() {
          _saveError = 'Une erreur est survenue lors de la suppression';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryId == null ? 'Ajouter une catégorie' : 'Modifier la catégorie'),
        actions: widget.categoryId != null
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: _confirmDelete,
                )
              ]
            : null,
      ),
      body: _isLoading
          ? const LoadingView(message: 'Chargement des détails...')
          : _loadError != null
              ? ErrorView(message: _loadError!, onRetry: _loadCategory)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_saveError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _saveError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      AppTextField(
                        controller: _nameController,
                        label: 'Nom *',
                        errorText: _nameError,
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
                      const SizedBox(height: 24),
                      AppButton(
                        label: widget.categoryId == null ? 'Créer la catégorie' : 'Enregistrer les modifications',
                        isLoading: _isSaving,
                        onPressed: _submitForm,
                        expanded: true,
                      ),
                    ],
                  ),
                ),
    );
  }
}
