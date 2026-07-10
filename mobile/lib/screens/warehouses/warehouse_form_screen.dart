import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/network/api_exception.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/warehouse_map.dart';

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
  bool _active = true;

  bool _isLoading = false;
  String? _loadError;

  bool _isSaving = false;
  String? _saveError;

  String? _nameError;

  int _step = 0;
  double? _latitude;
  double? _longitude;
  bool _skipMap = false;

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
        _active = warehouse.active;
        _latitude = warehouse.latitude;
        _longitude = warehouse.longitude;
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

  void _goToMapStep() {
    if (!_validateForm()) return;
    setState(() {
      _step = 1;
      _saveError = null;
    });
  }

  Future<void> _submitForm() async {
    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final lat = _skipMap ? null : _latitude;
    final lng = _skipMap ? null : _longitude;

    try {
      if (widget.warehouseId == null) {
        await _warehouseService.createWarehouse(
          name: _nameController.text.trim(),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          latitude: lat,
          longitude: lng,
          active: _active,
        );
      } else {
        await _warehouseService.updateWarehouse(
          id: widget.warehouseId!,
          name: _nameController.text.trim(),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          latitude: lat,
          longitude: lng,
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
    } catch (_) {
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
      } catch (_) {
        setState(() {
          _saveError = 'Une erreur est survenue lors de la suppression';
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _nameController,
          label: 'Nom *',
          errorText: _nameError,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _locationController,
          label: 'Emplacement (adresse)',
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Actif'),
          value: _active,
          onChanged: _isSaving
              ? null
              : (value) {
                  setState(() => _active = value);
                },
        ),
        const SizedBox(height: 24),
        AppButton(
          label: 'Continuer — choisir sur la carte',
          icon: Icons.map_outlined,
          onPressed: _goToMapStep,
          expanded: true,
        ),
      ],
    );
  }

  Widget _buildMapStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Emplacement GPS',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Recherchez une adresse ou placez le marqueur sur la carte. '
          'Les entrepôts existants sans coordonnées restent valides.',
        ),
        const SizedBox(height: 16),
        WarehouseMapPicker(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
          onLocationChanged: (LatLng pos) {
            _latitude = pos.latitude;
            _longitude = pos.longitude;
            _skipMap = false;
          },
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Enregistrer sans coordonnées GPS'),
          subtitle: const Text('Conserver uniquement l\'adresse textuelle'),
          value: _skipMap,
          onChanged: (value) => setState(() => _skipMap = value),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Retour',
                variant: AppButtonVariant.outlined,
                onPressed: _isSaving ? null : () => setState(() => _step = 0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: AppButton(
                label: widget.warehouseId == null
                    ? 'Créer l\'entrepôt'
                    : 'Enregistrer',
                isLoading: _isSaving,
                onPressed: _submitForm,
              ),
            ),
          ],
        ),
      ],
    );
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
                ),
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
                      if (_step == 0) _buildInfoStep() else _buildMapStep(),
                    ],
                  ),
                ),
    );
  }
}
