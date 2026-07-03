import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/stock_model.dart';
import '../services/stock_service.dart';

class StockProvider extends ChangeNotifier {
  final StockService _stockService;

  bool isLoading = false;
  String? errorMessage;
  List<StockModel> stocks = [];

  StockProvider({StockService? stockService})
      : _stockService = stockService ?? StockService();

  Future<void> loadStocks() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      stocks = await _stockService.getStocks();
      errorMessage = null;
    } on ApiException catch (e) {
      errorMessage = e.message;
      stocks = [];
    } catch (_) {
      errorMessage = 'Impossible de charger les stocks';
      stocks = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
