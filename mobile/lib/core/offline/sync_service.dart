import '../../models/movement_model.dart';
import '../../services/movement_service.dart';
import 'connectivity_service.dart';
import 'offline_queue_service.dart';

class SyncService {
  final MovementService _movementService;
  final OfflineQueueService _queueService;
  final ConnectivityService _connectivityService;

  SyncService({
    MovementService? movementService,
    OfflineQueueService? queueService,
    ConnectivityService? connectivityService,
  })  : _movementService = movementService ?? MovementService(),
        _queueService = queueService ?? OfflineQueueService(),
        _connectivityService = connectivityService ?? ConnectivityService();

  Future<int> syncPendingOperations() async {
    if (!await _connectivityService.isOnline()) {
      return 0;
    }

    final pending = await _queueService.getPending();
    var synced = 0;

    for (final op in pending) {
      try {
        await _executeOperation(op);
        await _queueService.remove(op.id);
        synced++;
      } catch (_) {
        if (op.retryCount >= 5) {
          await _queueService.remove(op.id);
        } else {
          await _queueService.update(op.copyWithRetry());
        }
      }
    }

    return synced;
  }

  Future<void> _executeOperation(PendingOperation op) async {
    switch (op.type) {
      case 'in':
        await _movementService.createInMovement(
          productId: op.payload['productId'] as int,
          destinationWarehouseId: op.payload['destinationWarehouseId'] as int,
          quantity: op.payload['quantity'] as int,
          reason: op.payload['reason'] as String?,
        );
      case 'out':
        await _movementService.createOutMovement(
          productId: op.payload['productId'] as int,
          sourceWarehouseId: op.payload['sourceWarehouseId'] as int,
          quantity: op.payload['quantity'] as int,
          reason: op.payload['reason'] as String?,
        );
      case 'transfer':
        await _movementService.createTransferMovement(
          productId: op.payload['productId'] as int,
          sourceWarehouseId: op.payload['sourceWarehouseId'] as int,
          destinationWarehouseId: op.payload['destinationWarehouseId'] as int,
          quantity: op.payload['quantity'] as int,
          reason: op.payload['reason'] as String?,
        );
      case 'adjustment':
        await _movementService.createAdjustmentMovement(
          productId: op.payload['productId'] as int,
          warehouseId: op.payload['warehouseId'] as int,
          newQuantity: op.payload['newQuantity'] as int,
          reason: op.payload['reason'] as String?,
        );
      default:
        throw UnsupportedError('Unknown operation type: ${op.type}');
    }
  }

  Future<List<PendingOperation>> getPendingOperations() =>
      _queueService.getPending();
}

/// Movement service wrapper that queues operations when offline.
class OfflineAwareMovementService {
  final MovementService _movementService;
  final OfflineQueueService _queueService;
  final ConnectivityService _connectivityService;

  OfflineAwareMovementService({
    MovementService? movementService,
    OfflineQueueService? queueService,
    ConnectivityService? connectivityService,
  })  : _movementService = movementService ?? MovementService(),
        _queueService = queueService ?? OfflineQueueService(),
        _connectivityService = connectivityService ?? ConnectivityService();

  Future<({MovementModel? movement, bool queued})> createInMovement({
    required int productId,
    required int destinationWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final payload = {
      'productId': productId,
      'destinationWarehouseId': destinationWarehouseId,
      'quantity': quantity,
      'reason': reason,
    };
    return _executeOrQueue('in', payload, () => _movementService.createInMovement(
          productId: productId,
          destinationWarehouseId: destinationWarehouseId,
          quantity: quantity,
          reason: reason,
        ));
  }

  Future<({MovementModel? movement, bool queued})> createOutMovement({
    required int productId,
    required int sourceWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final payload = {
      'productId': productId,
      'sourceWarehouseId': sourceWarehouseId,
      'quantity': quantity,
      'reason': reason,
    };
    return _executeOrQueue('out', payload, () => _movementService.createOutMovement(
          productId: productId,
          sourceWarehouseId: sourceWarehouseId,
          quantity: quantity,
          reason: reason,
        ));
  }

  Future<({MovementModel? movement, bool queued})> createTransferMovement({
    required int productId,
    required int sourceWarehouseId,
    required int destinationWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final payload = {
      'productId': productId,
      'sourceWarehouseId': sourceWarehouseId,
      'destinationWarehouseId': destinationWarehouseId,
      'quantity': quantity,
      'reason': reason,
    };
    return _executeOrQueue('transfer', payload, () => _movementService.createTransferMovement(
          productId: productId,
          sourceWarehouseId: sourceWarehouseId,
          destinationWarehouseId: destinationWarehouseId,
          quantity: quantity,
          reason: reason,
        ));
  }

  Future<({MovementModel? movement, bool queued})> createAdjustmentMovement({
    required int productId,
    required int warehouseId,
    required int newQuantity,
    String? reason,
  }) async {
    final payload = {
      'productId': productId,
      'warehouseId': warehouseId,
      'newQuantity': newQuantity,
      'reason': reason,
    };
    return _executeOrQueue('adjustment', payload, () => _movementService.createAdjustmentMovement(
          productId: productId,
          warehouseId: warehouseId,
          newQuantity: newQuantity,
          reason: reason,
        ));
  }

  Future<({MovementModel? movement, bool queued})> _executeOrQueue(
    String type,
    Map<String, dynamic> payload,
    Future<MovementModel> Function() onlineCall,
  ) async {
    if (!await _connectivityService.isOnline()) {
      await _queueService.enqueue(type, payload);
      return (movement: null, queued: true);
    }

    try {
      final movement = await onlineCall();
      return (movement: movement, queued: false);
    } catch (e) {
      final message = e.toString().toLowerCase();
      if (message.contains('joindre') ||
          message.contains('réseau') ||
          message.contains('timeout') ||
          message.contains('connection')) {
        await _queueService.enqueue(type, payload);
        return (movement: null, queued: true);
      }
      rethrow;
    }
  }
}
