import '../core/network/api_client.dart';
import '../models/warehouse_model.dart';

class WarehouseService {
  final ApiClient _apiClient;

  WarehouseService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<List<WarehouseModel>> getWarehouses() async {
    final response = await _apiClient.get<List<WarehouseModel>>(
      '/warehouses',
      fromJson: (json) => (json as List)
          .map((e) => WarehouseModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<WarehouseModel> getWarehouseById(int id) async {
    final response = await _apiClient.get<WarehouseModel>(
      '/warehouses/$id',
      fromJson: (json) => WarehouseModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<WarehouseModel> createWarehouse({
    required String name,
    String? location,
    double? latitude,
    double? longitude,
    bool active = true,
  }) async {
    final response = await _apiClient.post<WarehouseModel>(
      '/warehouses',
      data: {
        'name': name,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'active': active,
      },
      fromJson: (json) => WarehouseModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<WarehouseModel> updateWarehouse({
    required int id,
    required String name,
    String? location,
    double? latitude,
    double? longitude,
    bool active = true,
  }) async {
    final response = await _apiClient.put<WarehouseModel>(
      '/warehouses/$id',
      data: {
        'name': name,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'active': active,
      },
      fromJson: (json) => WarehouseModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<void> deleteWarehouse(int id) async {
    await _apiClient.delete<void>(
      '/warehouses/$id',
    );
  }
}
