import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../models/transport_task_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/transport_task_service.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class TransportTaskListScreen extends StatefulWidget {
  const TransportTaskListScreen({super.key});

  @override
  State<TransportTaskListScreen> createState() => _TransportTaskListScreenState();
}

class _TransportTaskListScreenState extends State<TransportTaskListScreen> {
  final TransportTaskService _service = TransportTaskService();

  bool _loading = true;
  String? _error;
  List<TransportTaskModel> _tasks = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tasks = await _service.getTasks();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger les transports';
        _loading = false;
      });
    }
  }

  StatusBadgeVariant _badgeVariant(TransportStatus status) {
    switch (status) {
      case TransportStatus.available:
        return StatusBadgeVariant.success;
      case TransportStatus.inProgress:
        return StatusBadgeVariant.warning;
      case TransportStatus.completed:
        return StatusBadgeVariant.neutral;
      case TransportStatus.cancelled:
        return StatusBadgeVariant.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTransporter = context.watch<AuthProvider>().isStockTransporter;

    return Scaffold(
      appBar: AppBar(
        title: Text(isTransporter ? 'Livraisons disponibles' : 'Transports'),
      ),
      body: _loading
          ? const LoadingView(message: 'Chargement...')
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _tasks.isEmpty
                  ? const EmptyView(
                      message: 'Aucun transport disponible pour le moment.',
                      icon: Icons.local_shipping_outlined,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        itemCount: _tasks.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final task = _tasks[index];
                          final linesSummary = task.items.isNotEmpty
                              ? task.items
                                  .map((i) => '${i.productName} x${i.quantity}')
                                  .join(', ')
                              : 'Qté: ${task.quantity}';
                          return ListItemCard(
                            title: task.displayTitle,
                            subtitle:
                                '${task.taskType.label} · ${task.productCount} produit(s)\n'
                                '${task.sourceWarehouseName} → ${task.destinationWarehouseName}\n'
                                '$linesSummary',
                            leadingIcon: task.taskType == TransportTaskType.clientDelivery
                                ? Icons.delivery_dining
                                : Icons.local_shipping_outlined,
                            leadingColor: AppColors.secondary,
                            trailing: StatusBadge(
                              label: task.statusLabel,
                              variant: _badgeVariant(task.status),
                            ),
                            onTap: () async {
                              await context.push('/transports/${task.id}');
                              _load();
                            },
                          );
                        },
                      ),
                    ),
    );
  }
}
