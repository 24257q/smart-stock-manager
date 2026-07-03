import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/alert_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/alert_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final AlertService _alertService = AlertService();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  bool _isLoading = true;
  String? _errorMessage;
  List<AlertModel> _alerts = [];
  bool _onlyUnread = false;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final List<AlertModel> alerts = _onlyUnread
          ? await _alertService.getUnreadAlerts()
          : await _alertService.getAlerts();

      // Sort newest first
      alerts.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

      if (!mounted) return;
      setState(() {
        _alerts = alerts;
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
        _errorMessage = 'Impossible de charger les alertes';
        _isLoading = false;
      });
    }
  }

  Future<void> _markAsRead(AlertModel alert) async {
    try {
      await _alertService.markAsRead(alert.id);
      await _loadAlerts();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  String _getTypeLabel(AlertType type) {
    switch (type) {
      case AlertType.lowStock:
        return 'Stock faible';
      case AlertType.outOfStock:
        return 'Rupture de stock';
      case AlertType.system:
        return 'Système';
    }
  }

  @override
  Widget build(BuildContext context) {
    final canMarkRead = !context.watch<AuthProvider>().isReadOnly;

    return Scaffold(
      appBar: AppBar(title: const Text('Alertes')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: !_onlyUnread,
                  onSelected: (val) {
                    if (val) {
                      setState(() => _onlyUnread = false);
                      _loadAlerts();
                    }
                  },
                ),
                const SizedBox(width: 16),
                ChoiceChip(
                  label: const Text('Non lues'),
                  selected: _onlyUnread,
                  onSelected: (val) {
                    if (val) {
                      setState(() => _onlyUnread = true);
                      _loadAlerts();
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const LoadingView(message: 'Chargement des alertes...')
                : _errorMessage != null
                    ? ErrorView(message: _errorMessage!, onRetry: _loadAlerts)
                    : _alerts.isEmpty
                        ? const EmptyView(
                            message: 'Aucune alerte disponible.',
                            icon: Icons.notifications_none,
                          )
                        : RefreshIndicator(
                            onRefresh: _loadAlerts,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _alerts.length,
                              itemBuilder: (context, index) {
                                final alert = _alerts[index];

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  color: alert.read
                                      ? null
                                      : Theme.of(context)
                                          .colorScheme
                                          .primaryContainer
                                          .withAlpha(51),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              child: StatusBadge(
                                                label: _getTypeLabel(alert.type),
                                                variant: alert.type == AlertType.lowStock
                                                    ? StatusBadgeVariant.warning
                                                    : alert.type == AlertType.outOfStock
                                                        ? StatusBadgeVariant.danger
                                                        : StatusBadgeVariant.neutral,
                                              ),
                                            ),
                                            if (alert.createdAt != null)
                                              Text(
                                                _dateFormat.format(alert.createdAt!),
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          alert.message,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Produit : ${alert.productName ?? 'Produit #${alert.productId}'}',
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Entrepôt : ${alert.warehouseName ?? 'Entrepôt #${alert.warehouseId}'}',
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                        if (!alert.read && canMarkRead) ...[
                                          const SizedBox(height: 12),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: AppButton(
                                              label: 'Marquer comme lue',
                                              icon: Icons.check_rounded,
                                              onPressed: () => _markAsRead(alert),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
