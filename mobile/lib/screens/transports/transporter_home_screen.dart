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

/// Dedicated home for STOCK_TRANSPORTER — deliveries and transfers only.
class TransporterHomeScreen extends StatefulWidget {
  const TransporterHomeScreen({super.key});

  @override
  State<TransporterHomeScreen> createState() => _TransporterHomeScreenState();
}

class _TransporterHomeScreenState extends State<TransporterHomeScreen>
    with SingleTickerProviderStateMixin {
  final TransportTaskService _service = TransportTaskService();
  late TabController _tabController;

  bool _loading = true;
  String? _error;
  List<TransportTaskModel> _tasks = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _load();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  TransportStatus? get _currentFilter {
    switch (_tabController.index) {
      case 0:
        return TransportStatus.available;
      case 1:
        return TransportStatus.inProgress;
      case 2:
        return TransportStatus.completed;
      default:
        return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tasks = await _service.getTasks(status: _currentFilter);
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
        _error = 'Impossible de charger les livraisons';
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

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Livraisons'),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Disponibles'),
            Tab(text: 'En cours'),
            Tab(text: 'Terminées'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Paramètres',
            onPressed: () => context.push('/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                'Bonjour, ${user.firstName}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Expanded(
            child: _loading
                ? const LoadingView(message: 'Chargement...')
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : _tasks.isEmpty
                        ? EmptyView(
                            message: _emptyMessage(),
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
                                  leadingIcon:
                                      task.taskType == TransportTaskType.clientDelivery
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
          ),
        ],
      ),
    );
  }

  String _emptyMessage() {
    switch (_tabController.index) {
      case 0:
        return 'Aucune livraison ou transfert disponible.';
      case 1:
        return 'Aucune livraison en cours.';
      case 2:
        return 'Aucune livraison terminée.';
      default:
        return 'Aucune livraison.';
    }
  }
}
