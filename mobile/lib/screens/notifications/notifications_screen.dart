import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/inbox_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.initialCategory});

  final InboxCategory? initialCategory;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');
  bool _onlyUnread = false;
  InboxCategory? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _categoryFilter = widget.initialCategory;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().refresh();
      context.read<NotificationProvider>().ensureRealtimeConnected();
    });
  }

  Future<void> _markAsRead(InboxItemModel item) async {
    if (item.read) return;
    try {
      await context.read<NotificationProvider>().markAsRead(item);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _dismiss(InboxItemModel item) async {
    try {
      await context.read<NotificationProvider>().dismiss(item);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  List<InboxItemModel> _filteredItems(NotificationProvider provider) {
    var list = _onlyUnread
        ? provider.items.where((item) => !item.read).toList()
        : provider.items;
    if (_categoryFilter != null) {
      list = list.where((item) => item.category == _categoryFilter).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final canMarkRead = !context.watch<AuthProvider>().isReadOnly;
    final items = _filteredItems(provider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Centre de notifications'),
        actions: [
          if (provider.isRealtimeConnected)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.circle, color: Colors.green, size: 10),
            ),
          if (provider.pendingSyncCount > 0)
            TextButton.icon(
              onPressed: () => provider.syncPending(),
              icon: const Icon(Icons.sync, size: 18),
              label: Text('Sync (${provider.pendingSyncCount})'),
            ),
          IconButton(
            icon: Icon(_onlyUnread ? Icons.mark_email_read : Icons.filter_list),
            onPressed: () => setState(() => _onlyUnread = !_onlyUnread),
            tooltip: _onlyUnread ? 'Toutes' : 'Non lues',
          ),
        ],
      ),
      body: Column(
        children: [
          if (!provider.isOnline)
            MaterialBanner(
              content: const Text('Mode hors ligne — les actions seront synchronisées automatiquement'),
              leading: const Icon(Icons.cloud_off),
              backgroundColor: Colors.orange.shade50,
              actions: [TextButton(onPressed: () {}, child: const SizedBox.shrink())],
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Toutes'),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                ...InboxCategory.values.map((category) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(category.label),
                      selected: _categoryFilter == category,
                      onSelected: (_) => setState(() => _categoryFilter = category),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const LoadingView(message: 'Chargement...')
                : provider.errorMessage != null
                    ? ErrorView(message: provider.errorMessage!, onRetry: provider.refresh)
                    : items.isEmpty
                        ? const EmptyView(message: 'Aucune notification')
                        : RefreshIndicator(
                            onRefresh: provider.refresh,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: items.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final item = items[index];
                                return Card(
                                  color: item.read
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
                                          children: [
                                            Icon(
                                              _iconForCategory(item.category),
                                              color: item.read
                                                  ? Colors.grey
                                                  : Theme.of(context).colorScheme.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                style: TextStyle(
                                                  fontWeight:
                                                      item.read ? FontWeight.normal : FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            _priorityBadge(item),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(item.message),
                                        if (item.productName != null) ...[
                                          const SizedBox(height: 6),
                                          Text('Produit : ${item.productName}'),
                                        ],
                                        if (item.warehouseName != null) ...[
                                          const SizedBox(height: 2),
                                          Text('Entrepôt : ${item.warehouseName}'),
                                        ],
                                        if (item.createdAt != null) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            _dateFormat.format(item.createdAt!),
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                        if (!item.read && canMarkRead) ...[
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              AppButton(
                                                label: 'Marquer comme lue',
                                                icon: Icons.check_rounded,
                                                variant: AppButtonVariant.outlined,
                                                onPressed: () => _markAsRead(item),
                                              ),
                                              const SizedBox(width: 8),
                                              AppButton(
                                                label: 'Supprimer',
                                                icon: Icons.close_rounded,
                                                variant: AppButtonVariant.danger,
                                                onPressed: () => _dismiss(item),
                                              ),
                                            ],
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

  Widget _priorityBadge(InboxItemModel item) {
    switch (item.priority) {
      case InboxPriority.critical:
        return const StatusBadge(label: 'Critique', variant: StatusBadgeVariant.danger);
      case InboxPriority.high:
        return const StatusBadge(label: 'Haute', variant: StatusBadgeVariant.warning);
      case InboxPriority.low:
        return const StatusBadge(label: 'Basse', variant: StatusBadgeVariant.neutral);
      case InboxPriority.normal:
        return item.read
            ? const SizedBox.shrink()
            : const StatusBadge(label: 'Nouveau', variant: StatusBadgeVariant.warning);
    }
  }

  IconData _iconForCategory(InboxCategory category) {
    switch (category) {
      case InboxCategory.alert:
        return Icons.warning_amber;
      case InboxCategory.stockMovement:
        return Icons.swap_horiz;
      case InboxCategory.redistribution:
        return Icons.compare_arrows;
      case InboxCategory.system:
        return Icons.notifications;
    }
  }
}
