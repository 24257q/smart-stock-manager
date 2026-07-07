import '../core/network/api_client.dart';
import '../models/dashboard_kpi_model.dart';

class DashboardService {
  final ApiClient _apiClient;

  DashboardService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<DashboardKpiModel> getKpis() async {
    final response = await _apiClient.get<DashboardKpiModel>(
      '/dashboard/kpis',
      fromJson: (json) => DashboardKpiModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }
}
