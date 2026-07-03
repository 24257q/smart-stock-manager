import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/error_view.dart';

class WarehouseFormScreen extends StatefulWidget {
  final int? warehouseId;

  const WarehouseFormScreen({super.key, this.warehouseId});

  @override
  State<WarehouseFormScreen> createState() => _WarehouseFormScreenState();
}

class _WarehouseFormScreenState extends State<WarehouseFormScreen> {
  final WarehouseService _warehouseService = WarehouseService();

  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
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
    if (widget.warehouseId != null) {
      _loadWarehouse();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadWarehouse() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final warehouse = await _warehouseService.getWarehouseById(widget.warehouseId!);
      setState(() {
        _nameController.text = warehouse.name;
        _locationController.text = warehouse.location ?? '';
        _descriptionController.text = warehouse.description ?? '';
        _active = warehouse.active;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _loadError = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _loadError = 'Impossible de charger les détails de l\'entrepôt';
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
      if (widget.warehouseId == null) {
        await _warehouseService.createWarehouse(
          name: _nameController.text.trim(),
          location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );
      } else {
        await _warehouseService.updateWarehouse(
          id: widget.warehouseId!,
          name: _nameController.text.trim(),
          location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.warehouseId == null
                ? 'Entrepôt créé avec succès'
                : 'Entrepôt modifié avec succès',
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
        title: const Text('Supprimer l\'entrepôt'),
        content: const Text('Voulez-vous vraiment supprimer cet entrepôt ?'),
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
        await _warehouseService.deleteWarehouse(widget.warehouseId!);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entrepôt supprimé avec succès')),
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
        title: Text(widget.warehouseId == null ? 'Ajouter un entrepôt' : 'Modifier l\'entrepôt'),
        actions: widget.warehouseId != null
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
              ? ErrorView(message: _loadError!, onRetry: _loadWarehouse)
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
                        controller: _locationController,
                        label: 'Emplacement',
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
                        label: widget.warehouseId == null ? 'Créer l\'entrepôt' : 'Enregistrer les modifications',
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
