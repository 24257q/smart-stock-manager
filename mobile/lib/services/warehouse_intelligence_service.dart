import '../core/network/api_client.dart';
import '../models/warehouse_intelligence_model.dart';

class WarehouseIntelligenceService {
  final ApiClient _apiClient;

  WarehouseIntelligenceService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<List<WarehouseMetricsModel>> getAllMetrics() async {
    final response = await _apiClient.get<List<WarehouseMetricsModel>>(
      '/warehouse-intelligence',
      fromJson: (json) => (json as List)
          .map((e) => WarehouseMetricsModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<WarehouseMetricsModel> getMetrics(int warehouseId) async {
    final response = await _apiClient.get<WarehouseMetricsModel>(
      '/warehouse-intelligence/$warehouseId',
      fromJson: (json) =>
          WarehouseMetricsModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<List<RedistributionSuggestionModel>> getRedistributionSuggestions() async {
    final response = await _apiClient.get<List<RedistributionSuggestionModel>>(
      '/warehouse-intelligence/redistribution-suggestions',
      fromJson: (json) => (json as List)
          .map((e) =>
              RedistributionSuggestionModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
