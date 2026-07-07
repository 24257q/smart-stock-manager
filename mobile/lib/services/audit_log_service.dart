import '../core/network/api_client.dart';
import '../models/audit_log_model.dart';

class AuditLogService {
  final ApiClient _apiClient;

  AuditLogService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<AuditLogModel>> getAuditLogs({
    String? action,
    String? entityType,
    int? userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _apiClient.get<List<AuditLogModel>>(
      '/audit-logs',
      queryParameters: {
        if (action != null) 'action': action,
        if (entityType != null) 'entityType': entityType,
        if (userId != null) 'userId': userId,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
      },
      fromJson: (json) => (json as List)
          .map((e) => AuditLogModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
