import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/dashboard_kpi_model.dart';
import '../models/warehouse_intelligence_model.dart';
import '../services/dashboard_service.dart';
import '../services/warehouse_intelligence_service.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardService _dashboardService;
  final WarehouseIntelligenceService _intelligenceService;

  bool isLoading = false;
  String? errorMessage;
  DashboardKpiModel? kpis;
  List<RedistributionSuggestionModel> redistributionSuggestions = [];

  DashboardProvider({
    DashboardService? dashboardService,
    WarehouseIntelligenceService? intelligenceService,
  })  : _dashboardService = dashboardService ?? DashboardService(),
        _intelligenceService =
            intelligenceService ?? WarehouseIntelligenceService();

  @Deprecated('Use kpis instead')
  DashboardSummary? get summary => kpis == null
      ? null
      : DashboardSummary(
          totalProducts: kpis!.totalProducts,
          lowStocks: kpis!.lowStockCount,
          unreadInbox: kpis!.unreadNotifications,
          totalWarehouses: kpis!.totalWarehouses,
          totalCategories: kpis!.totalCategories,
        );

  Future<void> loadSummary() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      kpis = await _dashboardService.getKpis();
      try {
        redistributionSuggestions =
            await _intelligenceService.getRedistributionSuggestions();
      } catch (_) {
        redistributionSuggestions = [];
      }
      errorMessage = null;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Erreur lors du chargement du tableau de bord';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }
}

/// Legacy summary for backward compatibility.
class DashboardSummary {
  final int totalProducts;
  final int lowStocks;
  final int unreadInbox;
  final int totalWarehouses;
  final int totalCategories;

  const DashboardSummary({
    required this.totalProducts,
    required this.lowStocks,
    required this.unreadInbox,
    required this.totalWarehouses,
    required this.totalCategories,
  });
}
