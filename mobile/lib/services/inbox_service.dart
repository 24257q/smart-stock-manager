import '../core/network/api_client.dart';
import '../models/inbox_model.dart';

class InboxService {
  final ApiClient _apiClient;

  InboxService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<InboxItemModel>> getInbox({InboxCategory? category}) async {
    final response = await _apiClient.get<List<InboxItemModel>>(
      '/inbox',
      queryParameters: category != null ? {'category': category.apiValue} : null,
      fromJson: (json) => (json as List)
          .map((e) => InboxItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<InboxItemModel>> getUnreadInbox({InboxCategory? category}) async {
    final response = await _apiClient.get<List<InboxItemModel>>(
      '/inbox/unread',
      queryParameters: category != null ? {'category': category.apiValue} : null,
      fromJson: (json) => (json as List)
          .map((e) => InboxItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<int> getUnreadCount() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/inbox/unread/count',
      fromJson: (json) => json as Map<String, dynamic>,
    );
    final data = response.data;
    if (data == null) return 0;
    return (data['count'] as num?)?.toInt() ?? 0;
  }

  Future<int> markAllAsRead({InboxCategory? category}) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      '/inbox/mark-all-read',
      queryParameters: category != null ? {'category': category.apiValue} : null,
      fromJson: (json) => json as Map<String, dynamic>,
    );
    return (response.data?['count'] as num?)?.toInt() ?? 0;
  }

  Future<InboxItemModel> markAsRead(String sourceType, int sourceId) async {
    final response = await _apiClient.put<InboxItemModel>(
      '/inbox/$sourceType/$sourceId/read',
      fromJson: (json) => InboxItemModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<InboxItemModel> dismiss(String sourceType, int sourceId) async {
    final response = await _apiClient.put<InboxItemModel>(
      '/inbox/$sourceType/$sourceId/dismiss',
      fromJson: (json) => InboxItemModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
