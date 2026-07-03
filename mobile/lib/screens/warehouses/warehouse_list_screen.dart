import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/warehouse_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/warehouse_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class WarehouseListScreen extends StatefulWidget {
  const WarehouseListScreen({super.key});

  @override
  State<WarehouseListScreen> createState() => _WarehouseListScreenState();
}

class _WarehouseListScreenState extends State<WarehouseListScreen> {
  final WarehouseService _warehouseService = WarehouseService();

  bool _isLoading = true;
  String? _errorMessage;
  List<WarehouseModel> _warehouses = [];

  @override
  void initState() {
    super.initState();
    _loadWarehouses();
  }

  Future<void> _loadWarehouses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final warehouses = await _warehouseService.getWarehouses();
      if (!mounted) return;
      setState(() {
        _warehouses = warehouses;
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
        _errorMessage = 'Impossible de charger les entrepôts';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmDelete(WarehouseModel warehouse) async {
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
      try {
        await _warehouseService.deleteWarehouse(warehouse.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entrepôt supprimé avec succès')),
        );
        _loadWarehouses();
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Une erreur est survenue lors de la suppression'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthProvider>().canManageWarehouses;

    return Scaffold(
      appBar: AppBar(title: const Text('Entrepôts')),
      body: _isLoading
          ? const LoadingView(message: 'Chargement des entrepôts...')
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadWarehouses)
              : _warehouses.isEmpty
                  ? EmptyView(
                      message: 'Aucun entrepôt disponible.',
                      buttonLabel: canManage ? 'Ajouter un entrepôt' : null,
                      onButtonPressed: canManage
                          ? () async {
                              final created =
                                  await context.push<bool>('/warehouses/new');
                              if (created == true) {
                                _loadWarehouses();
                              }
                            }
                          : null,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadWarehouses,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.pagePadding),
                        itemCount: _warehouses.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final warehouse = _warehouses[index];
                          return ListItemCard(
                            title: warehouse.name,
                            subtitle: warehouse.location,
                            leadingIcon: Icons.store_outlined,
                            leadingColor: AppColors.statTeal,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(
                                  label: warehouse.active ? 'Actif' : 'Inactif',
                                  variant: warehouse.active
                                      ? StatusBadgeVariant.success
                                      : StatusBadgeVariant.neutral,
                                ),
                                if (canManage)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    color: AppColors.danger,
                                    onPressed: () => _confirmDelete(warehouse),
                                  ),
                              ],
                            ),
                            onTap: canManage
                                ? () async {
                                    final updated = await context.push<bool>(
                                        '/warehouses/${warehouse.id}/edit');
                                    if (updated == true) {
                                      _loadWarehouses();
                                    }
                                  }
                                : null,
                          );
                        },
                      ),
                    ),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () async {
                final created = await context.push<bool>('/warehouses/new');
                if (created == true) {
                  _loadWarehouses();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
