import '../core/network/api_client.dart';
import '../models/alert_model.dart';

class AlertService {
  final ApiClient _apiClient;

  AlertService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<AlertModel>> getAlerts() async {
    final response = await _apiClient.get<List<AlertModel>>(
      '/alerts',
      fromJson: (json) => (json as List)
          .map((e) => AlertModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<AlertModel>> getUnreadAlerts() async {
    final response = await _apiClient.get<List<AlertModel>>(
      '/alerts/unread',
      fromJson: (json) => (json as List)
          .map((e) => AlertModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<AlertModel> markAsRead(int id) async {
    final response = await _apiClient.put<AlertModel>(
      '/alerts/$id/read',
      fromJson: (json) => AlertModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
