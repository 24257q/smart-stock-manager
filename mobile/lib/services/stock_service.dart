import '../core/network/api_client.dart';
import '../models/stock_model.dart';

class StockService {
  final ApiClient _apiClient;

  StockService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<StockModel>> getStocks() async {
    final response = await _apiClient.get<List<StockModel>>(
      '/stocks',
      fromJson: (json) => (json as List)
          .map((e) => StockModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<StockModel>> getLowStocks() async {
    final response = await _apiClient.get<List<StockModel>>(
      '/stocks/low',
      fromJson: (json) => (json as List)
          .map((e) => StockModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<StockModel>> getStocksByProduct(int productId) async {
    final response = await _apiClient.get<List<StockModel>>(
      '/stocks/product/$productId',
      fromJson: (json) => (json as List)
          .map((e) => StockModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<StockModel>> getStocksByWarehouse(int warehouseId) async {
    final response = await _apiClient.get<List<StockModel>>(
      '/stocks/warehouse/$warehouseId',
      fromJson: (json) => (json as List)
          .map((e) => StockModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
