import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../services/dashboard_service.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardService _dashboardService;

  bool isLoading = false;
  String? errorMessage;
  DashboardSummary? summary;

  DashboardProvider({DashboardService? dashboardService})
      : _dashboardService = dashboardService ?? DashboardService();

  Future<void> loadSummary() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      summary = await _dashboardService.getSummary();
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
