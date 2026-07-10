import '../core/network/api_client.dart';
import '../models/operation_line_model.dart';

class StockOperationService {
  final ApiClient _apiClient;

  StockOperationService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<StockOperationModel> batchIn({
    required int destinationWarehouseId,
    required List<OperationLineModel> lines,
    String? reason,
  }) async {
    final response = await _apiClient.post<StockOperationModel>(
      '/operations/batch/in',
      data: {
        'destinationWarehouseId': destinationWarehouseId,
        'lines': lines.map((l) => l.toJson()).toList(),
        'reason': reason,
      },
      fromJson: (json) =>
          StockOperationModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<StockOperationModel> batchOut({
    required int sourceWarehouseId,
    required List<OperationLineModel> lines,
    String? reason,
    bool deliveryRequired = false,
    String? clientName,
    String? deliveryMapsUrl,
  }) async {
    final response = await _apiClient.post<StockOperationModel>(
      '/operations/batch/out',
      data: {
        'sourceWarehouseId': sourceWarehouseId,
        'lines': lines.map((l) => l.toJson()).toList(),
        'reason': reason,
        'deliveryRequired': deliveryRequired,
        'clientName': clientName,
        'deliveryMapsUrl': deliveryMapsUrl,
      },
      fromJson: (json) =>
          StockOperationModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<StockOperationModel> batchTransfer({
    required int sourceWarehouseId,
    required int destinationWarehouseId,
    required List<OperationLineModel> lines,
    String? reason,
    bool requestTransport = false,
  }) async {
    final response = await _apiClient.post<StockOperationModel>(
      '/operations/batch/transfer',
      data: {
        'sourceWarehouseId': sourceWarehouseId,
        'destinationWarehouseId': destinationWarehouseId,
        'lines': lines.map((l) => l.toJson()).toList(),
        'reason': reason,
        'requestTransport': requestTransport,
      },
      fromJson: (json) =>
          StockOperationModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
