import 'product_service.dart';
import 'stock_service.dart';
import 'alert_service.dart';
import 'warehouse_service.dart';
import 'category_service.dart';

class DashboardSummary {
  final int totalProducts;
  final int lowStocks;
  final int unreadAlerts;
  final int totalWarehouses;
  final int totalCategories;

  const DashboardSummary({
    required this.totalProducts,
    required this.lowStocks,
    required this.unreadAlerts,
    required this.totalWarehouses,
    required this.totalCategories,
  });
}

/// Aggregates dashboard counters from several list endpoints.
/// Requires a COMPANY_ADMIN (or other company-scoped) user; SUPER_ADMIN is
/// not supported until the app sends `?companyId=` on list APIs.
class DashboardService {
  final ProductService _productService;
  final StockService _stockService;
  final AlertService _alertService;
  final WarehouseService _warehouseService;
  final CategoryService _categoryService;

  DashboardService({
    ProductService? productService,
    StockService? stockService,
    AlertService? alertService,
    WarehouseService? warehouseService,
    CategoryService? categoryService,
  })  : _productService = productService ?? ProductService(),
        _stockService = stockService ?? StockService(),
        _alertService = alertService ?? AlertService(),
        _warehouseService = warehouseService ?? WarehouseService(),
        _categoryService = categoryService ?? CategoryService();

  Future<DashboardSummary> getSummary() async {
    final results = await Future.wait([
      _productService.getProducts(),
      _stockService.getLowStocks(),
      _alertService.getUnreadAlerts(),
      _warehouseService.getWarehouses(),
      _categoryService.getCategories(),
    ]);

    return DashboardSummary(
      totalProducts: (results[0] as List).length,
      lowStocks: (results[1] as List).length,
      unreadAlerts: (results[2] as List).length,
      totalWarehouses: (results[3] as List).length,
      totalCategories: (results[4] as List).length,
    );
  }
}
