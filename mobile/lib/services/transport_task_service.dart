import '../core/network/api_client.dart';
import '../models/route_model.dart';
import '../models/transport_task_model.dart';

class TransportTaskService {
  final ApiClient _apiClient;

  TransportTaskService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<List<TransportTaskModel>> getTasks({TransportStatus? status}) async {
    final response = await _apiClient.get<List<TransportTaskModel>>(
      '/transports',
      queryParameters:
          status != null ? {'status': status.apiValue} : null,
      fromJson: (json) => (json as List)
          .map((e) => TransportTaskModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<TransportTaskModel> getTask(int id) async {
    final response = await _apiClient.get<TransportTaskModel>(
      '/transports/$id',
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> createTask({
    required int productId,
    required int sourceWarehouseId,
    required int destinationWarehouseId,
    required int quantity,
    String? reason,
  }) async {
    final response = await _apiClient.post<TransportTaskModel>(
      '/transports',
      data: {
        'productId': productId,
        'sourceWarehouseId': sourceWarehouseId,
        'destinationWarehouseId': destinationWarehouseId,
        'quantity': quantity,
        'reason': reason,
      },
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> takeTask(TransportTaskModel task) async {
    if (task.taskType == TransportTaskType.clientDelivery) {
      return takeDelivery(task.id);
    }
    return takeTransfer(task.id);
  }

  Future<TransportTaskModel> takeTransfer(int id) async {
    final response = await _apiClient.post<TransportTaskModel>(
      '/transports/$id/take',
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> takeDelivery(int id) async {
    final response = await _apiClient.put<TransportTaskModel>(
      '/deliveries/$id/take',
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> completeTask(TransportTaskModel task) async {
    if (task.taskType == TransportTaskType.clientDelivery) {
      return completeDelivery(task.id);
    }
    return completeTransfer(task.id);
  }

  Future<TransportTaskModel> completeTransfer(int id) async {
    final response = await _apiClient.post<TransportTaskModel>(
      '/transports/$id/complete',
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> completeDelivery(int id) async {
    final response = await _apiClient.put<TransportTaskModel>(
      '/deliveries/$id/complete',
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> cancelTask(TransportTaskModel task, String reason) async {
    if (task.taskType == TransportTaskType.clientDelivery) {
      return cancelDelivery(task.id, reason);
    }
    return cancelTransfer(task.id, reason);
  }

  Future<TransportTaskModel> cancelTransfer(int id, String reason) async {
    final response = await _apiClient.post<TransportTaskModel>(
      '/transports/$id/cancel',
      data: {'reason': reason},
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<TransportTaskModel> cancelDelivery(int id, String reason) async {
    final response = await _apiClient.put<TransportTaskModel>(
      '/deliveries/$id/cancel',
      data: {'reason': reason},
      fromJson: (json) =>
          TransportTaskModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<RouteModel> getRoute(int transportTaskId, {bool refresh = false}) async {
    final response = await _apiClient.get<RouteModel>(
      '/transports/$transportTaskId/route',
      queryParameters: refresh ? {'refresh': 'true'} : null,
      fromJson: (json) => RouteModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<RouteModel> getRouteForCoordinates({
    required double originLat,
    required double originLng,
    required double destinationLat,
    required double destinationLng,
    bool refresh = false,
  }) async {
    final response = await _apiClient.get<RouteModel>(
      '/maps/route',
      queryParameters: {
        'originLat': originLat,
        'originLng': originLng,
        'destinationLat': destinationLat,
        'destinationLng': destinationLng,
        if (refresh) 'refresh': 'true',
      },
      fromJson: (json) => RouteModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
