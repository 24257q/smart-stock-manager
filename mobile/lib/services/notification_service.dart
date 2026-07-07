import '../core/network/api_client.dart';
import '../models/notification_model.dart';

class NotificationService {
  final ApiClient _apiClient;

  NotificationService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<NotificationModel>> getNotifications() async {
    final response = await _apiClient.get<List<NotificationModel>>(
      '/notifications',
      fromJson: (json) => (json as List)
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<NotificationModel>> getUnreadNotifications() async {
    final response = await _apiClient.get<List<NotificationModel>>(
      '/notifications/unread',
      fromJson: (json) => (json as List)
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<NotificationModel> markAsRead(int id) async {
    final response = await _apiClient.put<NotificationModel>(
      '/notifications/$id/read',
      fromJson: (json) => NotificationModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
