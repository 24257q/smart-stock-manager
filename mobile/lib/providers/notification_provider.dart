import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/offline/connectivity_service.dart';
import '../core/offline/offline_queue_service.dart';
import '../core/offline/sync_service.dart';
import '../models/inbox_model.dart';
import '../services/inbox_service.dart';
import '../services/realtime_stream_service.dart';

class NotificationProvider extends ChangeNotifier {
  final InboxService _inboxService;
  final SyncService _syncService;
  final ConnectivityService _connectivityService;
  final RealtimeStreamService _realtimeStreamService;

  List<InboxItemModel> items = [];
  int unreadCount = 0;
  int pendingSyncCount = 0;
  bool isOnline = true;
  bool isLoading = false;
  bool isRealtimeConnected = false;
  String? errorMessage;

  Timer? _pollTimer;
  Timer? _refreshDebounce;
  StreamSubscription? _connectivitySub;
  VoidCallback? _dashboardRefreshCallback;
  final StreamController<String> _dataChangedController =
      StreamController<String>.broadcast();

  Stream<String> get onDataChanged => _dataChangedController.stream;

  NotificationProvider({
    InboxService? inboxService,
    SyncService? syncService,
    ConnectivityService? connectivityService,
    RealtimeStreamService? realtimeStreamService,
  })  : _inboxService = inboxService ?? InboxService(),
        _syncService = syncService ?? SyncService(),
        _connectivityService = connectivityService ?? ConnectivityService(),
        _realtimeStreamService = realtimeStreamService ?? RealtimeStreamService();

  void registerDashboardRefresh(VoidCallback callback) {
    _dashboardRefreshCallback = callback;
  }

  /// Call after login or when restoring session — SSE needs a JWT token.
  Future<void> onUserAuthenticated() async {
    await refresh();
    await _connectRealtime();
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => refresh(silent: true));
  }

  Future<void> ensureRealtimeConnected() async {
    if (!_realtimeStreamService.isConnected) {
      await _connectRealtime();
    }
    await refresh(silent: true);
  }

  Future<void> onUserLoggedOut() async {
    _pollTimer?.cancel();
    await _realtimeStreamService.disconnect();
    items = [];
    unreadCount = 0;
    isRealtimeConnected = false;
    notifyListeners();
  }

  Future<void> initialize() async {
    _connectivitySub = _connectivityService.onConnectivityChanged.listen((_) async {
      final online = await _connectivityService.isOnline();
      if (online && !isOnline) {
        await syncPending();
        if (items.isNotEmpty || unreadCount > 0) {
          await _connectRealtime();
        }
      }
      isOnline = online;
      notifyListeners();
    });
  }

  Future<void> _connectRealtime() async {
    isOnline = await _connectivityService.isOnline();
    if (!isOnline) return;

    await _realtimeStreamService.connect(_handleRealtimeEvent);
    isRealtimeConnected = _realtimeStreamService.isConnected;
    notifyListeners();
  }

  void _handleRealtimeEvent(String eventType, Map<String, dynamic>? payload) {
    isRealtimeConnected = _realtimeStreamService.isConnected;

    switch (eventType) {
      case 'notification':
      case 'alert_created':
        _scheduleRefresh();
        _emitDataChanged(eventType);
        break;
      case 'dashboard_refresh':
      case 'stock_updated':
      case 'movement_created':
      case 'catalog_changed':
        _scheduleRefresh();
        _emitDataChanged(eventType);
        break;
      case 'connected':
        break;
      default:
        _emitDataChanged(eventType);
        break;
    }
    notifyListeners();
  }

  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 100), () {
      refresh(silent: true);
    });
  }

  void _emitDataChanged(String reason) {
    _dataChangedController.add(reason);
    _dashboardRefreshCallback?.call();
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      isLoading = true;
      errorMessage = null;
      notifyListeners();
    }

    try {
      isOnline = await _connectivityService.isOnline();
      pendingSyncCount = await OfflineQueueService().pendingCount();

      if (isOnline) {
        final results = await Future.wait([
          _inboxService.getUnreadCount(),
          _inboxService.getInbox(),
        ]);
        unreadCount = results[0] as int;
        items = results[1] as List<InboxItemModel>;
      } else {
        unreadCount = 0;
      }

      if (!silent) {
        isLoading = false;
      }
      notifyListeners();
    } catch (e, stackTrace) {
      debugPrint('Notification refresh failed: $e');
      debugPrint('$stackTrace');
      if (!silent) {
        errorMessage = 'Impossible de charger le centre de notifications';
        isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> markAsRead(InboxItemModel item) async {
    await _inboxService.markAsRead(item.sourceType, item.sourceId);
    await refresh();
  }

  Future<void> markAllVisibleAsRead() async {
    try {
      await _inboxService.markAllAsRead();
      await refresh(silent: true);
    } catch (_) {
      // Non-blocking: badge will sync on next refresh
    }
  }

  Future<void> dismiss(InboxItemModel item) async {
    await _inboxService.dismiss(item.sourceType, item.sourceId);
    await refresh();
  }

  Future<int> syncPending() async {
    final synced = await _syncService.syncPendingOperations();
    pendingSyncCount = await OfflineQueueService().pendingCount();
    if (synced > 0) {
      await refresh();
      _emitDataChanged('offline_sync');
    }
    notifyListeners();
    return synced;
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _refreshDebounce?.cancel();
    _connectivitySub?.cancel();
    _dataChangedController.close();
    _realtimeStreamService.disconnect();
    super.dispose();
  }
}
