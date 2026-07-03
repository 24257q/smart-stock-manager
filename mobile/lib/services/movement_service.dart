import '../core/network/api_client.dart';
import '../models/movement_model.dart';

class MovementService {
  final ApiClient _apiClient;

  MovementService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<MovementModel>> getHistory({
    int? productId,
    int? warehouseId,
    String? type,
    DateTime? startDate,
    DateTime? endDate,
    int? userId,
  }) async {
    final response = await _apiClient.get<List<MovementModel>>(
      '/movements/history',
      queryParameters: {
        'productId': ?productId,
        'warehouseId': ?warehouseId,
        'type': ?type,
        'startDate': ?startDate?.toIso8601String(),
        'endDate': ?endDate?.toIso8601String(),
        'userId': ?userId,
      },
      fromJson: (json) => (json as List)
          .map((e) => MovementModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<MovementModel> createInMovement({
    required int productId,
    required int destinationWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final response = await _apiClient.post<MovementModel>(
      '/movements/in',
      data: {
        'productId': productId,
        'destinationWarehouseId': destinationWarehouseId,
        'quantity': quantity,
        'reason': reason,
      },
      fromJson: (json) => MovementModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<MovementModel> createOutMovement({
    required int productId,
    required int sourceWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final response = await _apiClient.post<MovementModel>(
      '/movements/out',
      data: {
        'productId': productId,
        'sourceWarehouseId': sourceWarehouseId,
        'quantity': quantity,
        'reason': reason,
      },
      fromJson: (json) => MovementModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<MovementModel> createTransferMovement({
    required int productId,
    required int sourceWarehouseId,
    required int destinationWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final response = await _apiClient.post<MovementModel>(
      '/movements/transfer',
      data: {
        'productId': productId,
        'sourceWarehouseId': sourceWarehouseId,
        'destinationWarehouseId': destinationWarehouseId,
        'quantity': quantity,
        'reason': reason,
      },
      fromJson: (json) => MovementModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<MovementModel> createAdjustmentMovement({
    required int productId,
    required int warehouseId,
    required int newQuantity,
    String? reason,
  }) async {
    final response = await _apiClient.post<MovementModel>(
      '/movements/adjustment',
      data: {
        'productId': productId,
        'warehouseId': warehouseId,
        'newQuantity': newQuantity,
        'reason': reason,
      },
      fromJson: (json) => MovementModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
