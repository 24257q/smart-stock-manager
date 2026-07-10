import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/responsive.dart';
import '../../models/warehouse_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/warehouse_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/warehouse_map.dart';

class WarehouseDetailScreen extends StatefulWidget {
  final int warehouseId;

  const WarehouseDetailScreen({super.key, required this.warehouseId});

  @override
  State<WarehouseDetailScreen> createState() => _WarehouseDetailScreenState();
}

class _WarehouseDetailScreenState extends State<WarehouseDetailScreen> {
  final WarehouseService _warehouseService = WarehouseService();

  bool _isLoading = true;
  String? _errorMessage;
  WarehouseModel? _warehouse;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final warehouse = await _warehouseService.getWarehouseById(widget.warehouseId);
      if (!mounted) return;
      setState(() {
        _warehouse = warehouse;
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
        _errorMessage = 'Impossible de charger l\'entrepôt';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthProvider>().canManageWarehouses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails entrepôt'),
        actions: [
          if (canManage && _warehouse != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Modifier',
              onPressed: () async {
                final updated = await context.push<bool>(
                  '/warehouses/${widget.warehouseId}/edit',
                );
                if (updated == true) {
                  _load();
                }
              },
            ),
        ],
      ),
      body: _isLoading
          ? const LoadingView(message: 'Chargement...')
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _load)
              : _warehouse == null
                  ? const SizedBox.shrink()
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        children: [
                          Text(
                            _warehouse!.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          StatusBadge(
                            label: _warehouse!.active ? 'Actif' : 'Inactif',
                            variant: _warehouse!.active
                                ? StatusBadgeVariant.success
                                : StatusBadgeVariant.neutral,
                          ),
                          if (_warehouse!.location != null &&
                              _warehouse!.location!.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.place_outlined),
                              title: const Text('Emplacement'),
                              subtitle: Text(_warehouse!.location!),
                            ),
                          ],
                          const SizedBox(height: 16),
                          WarehouseMapView(
                            latitude: _warehouse!.latitude,
                            longitude: _warehouse!.longitude,
                            title: 'Localisation sur la carte',
                          ),
                          if (canManage) ...[
                            const SizedBox(height: 24),
                            AppButton(
                              label: 'Modifier l\'entrepôt',
                              icon: Icons.edit_outlined,
                              expanded: true,
                              onPressed: () async {
                                final updated = await context.push<bool>(
                                  '/warehouses/${widget.warehouseId}/edit',
                                );
                                if (updated == true) {
                                  _load();
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
    );
  }
}
