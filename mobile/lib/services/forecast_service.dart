import '../core/network/api_client.dart';
import '../models/forecast_model.dart';

class ForecastService {
  final ApiClient _apiClient;

  ForecastService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<ForecastModel> getProductForecast(int productId) async {
    final response = await _apiClient.get<ForecastModel>(
      '/forecasts/products/$productId',
      fromJson: (json) => ForecastModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
