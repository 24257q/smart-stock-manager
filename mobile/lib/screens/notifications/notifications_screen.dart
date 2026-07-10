import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/responsive.dart';
import '../../models/inbox_model.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/animated_fade_slide.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<NotificationProvider>();
      await provider.refresh();
      provider.ensureRealtimeConnected();
    });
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
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<NotificationProvider>();
    final items = _filteredItems(provider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationCenter),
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
              label: Text(l10n.syncLabel(provider.pendingSyncCount)),
            ),
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: l10n.markAllRead,
            onPressed: provider.unreadCount > 0
                ? () => provider.markAllVisibleAsRead()
                : null,
          ),
          IconButton(
            icon: Icon(_onlyUnread ? Icons.mark_email_read : Icons.filter_list),
            onPressed: () => setState(() => _onlyUnread = !_onlyUnread),
            tooltip: _onlyUnread ? l10n.filterAll : l10n.filterUnread,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!provider.isOnline)
            MaterialBanner(
              content: Text(l10n.offlineBanner),
              leading: const Icon(Icons.cloud_off),
              backgroundColor: Colors.orange.shade50,
              actions: [
                TextButton(onPressed: () {}, child: const SizedBox.shrink()),
              ],
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: Text(l10n.filterAll),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                ...InboxCategory.values.map((category) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(category.localizedLabel(l10n)),
                      selected: _categoryFilter == category,
                      onSelected: (_) =>
                          setState(() => _categoryFilter = category),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? LoadingView(message: l10n.loadingNotifications)
                : provider.errorMessage != null
                    ? ErrorView(
                        message: provider.errorMessage!,
                        onRetry: provider.refresh,
                      )
                    : items.isEmpty
                        ? EmptyView(message: l10n.noNotifications)
                        : RefreshIndicator(
                            onRefresh: provider.refresh,
                            child: ListView.separated(
                              padding: EdgeInsets.all(
                                  Responsive.pagePadding(context)),
                              itemCount: items.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final item = items[index];
                                return AnimatedFadeSlide(
                                  index: index,
                                  child: Dismissible(
                                    key: ValueKey(
                                        '${item.sourceType}-${item.sourceId}'),
                                    direction: DismissDirection.endToStart,
                                    onDismissed: (_) =>
                                        provider.dismiss(item),
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 20),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .errorContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        Icons.delete_outline,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onErrorContainer,
                                      ),
                                    ),
                                    child: Card(
                                      color: item.read
                                          ? null
                                          : Theme.of(context)
                                              .colorScheme
                                              .primaryContainer
                                              .withAlpha(51),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: item.read
                                            ? null
                                            : () => provider.markAsRead(item),
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    _iconForCategory(
                                                        item.category),
                                                    color: item.read
                                                        ? Colors.grey
                                                        : Theme.of(context)
                                                            .colorScheme
                                                            .primary,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      item.title,
                                                      style: TextStyle(
                                                        fontWeight: item.read
                                                            ? FontWeight.normal
                                                            : FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                  _priorityBadge(item, l10n),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Text(item.message),
                                              if (item.productName != null) ...[
                                                const SizedBox(height: 6),
                                                Text(l10n.productLabelValue(
                                                    item.productName!)),
                                              ],
                                              if (item.warehouseName !=
                                                  null) ...[
                                                const SizedBox(height: 2),
                                                Text(l10n.warehouseLabelValue(
                                                    item.warehouseName!)),
                                              ],
                                              if (item.createdAt != null) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  _dateFormat
                                                      .format(item.createdAt!),
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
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

  Widget _priorityBadge(InboxItemModel item, AppLocalizations l10n) {
    switch (item.priority) {
      case InboxPriority.critical:
        return StatusBadge(
            label: l10n.priorityCritical,
            variant: StatusBadgeVariant.danger);
      case InboxPriority.high:
        return StatusBadge(
            label: l10n.priorityHigh,
            variant: StatusBadgeVariant.warning);
      case InboxPriority.low:
        return StatusBadge(
            label: l10n.priorityLow,
            variant: StatusBadgeVariant.neutral);
      case InboxPriority.normal:
        return item.read
            ? const SizedBox.shrink()
            : StatusBadge(
                label: l10n.priorityNew,
                variant: StatusBadgeVariant.warning);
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
