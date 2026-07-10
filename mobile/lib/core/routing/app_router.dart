import 'package:go_router/go_router.dart';
import '../../core/routing/page_transitions.dart';
import '../../core/routing/app_routes.dart';
import '../../core/routing/transporter_route_guard.dart';
import '../../providers/auth_provider.dart';
import '../../models/inbox_model.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_company_screen.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/categories/category_list_screen.dart';
import '../../screens/categories/category_form_screen.dart';
import '../../screens/products/product_detail_screen.dart';
import '../../screens/products/product_form_screen.dart';
import '../../screens/products/product_list_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/settings/change_password_screen.dart';
import '../../screens/splash_screen.dart';
import '../../screens/stocks/stock_warehouse_list_screen.dart';
import '../../screens/stocks/stock_by_warehouse_screen.dart';
import '../../screens/transports/transporter_home_screen.dart';
import '../../screens/transports/transport_task_list_screen.dart';
import '../../screens/transports/transport_task_detail_screen.dart';
import '../../screens/warehouses/warehouse_list_screen.dart';
import '../../screens/warehouses/warehouse_detail_screen.dart';
import '../../screens/warehouses/warehouse_form_screen.dart';
import '../../screens/movements/stock_in_form_screen.dart';
import '../../screens/movements/stock_out_form_screen.dart';
import '../../screens/movements/stock_transfer_form_screen.dart';
import '../../screens/movements/stock_adjustment_form_screen.dart';
import '../../screens/movements/movement_history_screen.dart';
import '../../screens/scanner/barcode_scanner_screen.dart';
import '../../screens/forecast/product_forecast_screen.dart';
import '../../screens/audit/audit_logs_screen.dart';
import '../../screens/warehouses/warehouse_intelligence_screen.dart';
import '../../screens/users/user_list_screen.dart';
import '../../screens/users/user_form_screen.dart';
import '../../widgets/manage_users_guard.dart';
import '../../widgets/movement_guard.dart';
import '../../widgets/permission_guard.dart';

GoRouter createAppRouter(AuthProvider authProvider) {
  const publicRoutes = {'/login', '/register-company'};

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isAuthenticated = authProvider.isAuthenticated;

      if (location == '/splash') {
        return null;
      }

      if (!isAuthenticated && !publicRoutes.contains(location)) {
        return '/login';
      }

      if (isAuthenticated) {
        final home = AppRoutes.homeForRole(authProvider.currentUser?.appRole);

        if (location == '/login' || location == '/register-company') {
          return home;
        }

        if (authProvider.isStockTransporter) {
          if (location == AppRoutes.dashboard) {
            return AppRoutes.transporterHome;
          }
          if (!AppRoutes.isTransporterAllowed(location)) {
            return AppRoutes.transporterHome;
          }
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: '/register-company',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const RegisterCompanyScreen(),
        ),
      ),
      GoRoute(
        path: '/dashboard',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const TransporterRouteGuard(
            child: DashboardScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/transporter/deliveries',
        builder: (context, state) => const TransporterHomeScreen(),
      ),
      GoRoute(
        path: '/products',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const ProductListScreen(),
        ),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) {
              final barcode = state.uri.queryParameters['barcode'];
              return PermissionGuard(
                allowed: authProvider.canManageProducts,
                child: ProductFormScreen(initialBarcode: barcode),
              );
            },
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return ProductDetailScreen(productId: id);
            },
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return PermissionGuard(
                allowed: authProvider.canManageProducts,
                child: ProductFormScreen(productId: id),
              );
            },
          ),
          GoRoute(
            path: ':id/forecast',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return ProductForecastScreen(productId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/stocks',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const StockWarehouseListScreen(),
        ),
        routes: [
          GoRoute(
            path: 'warehouse/:warehouseId',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['warehouseId']!);
              return StockByWarehouseScreen(warehouseId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/transports',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const TransportTaskListScreen(),
        ),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return TransportTaskDetailScreen(taskId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/alerts',
        redirect: (context, state) => '/notifications?category=ALERT',
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) {
          final categoryParam = state.uri.queryParameters['category'];
          InboxCategory? initialCategory;
          if (categoryParam == 'ALERT') {
            initialCategory = InboxCategory.alert;
          }
          return fadeSlidePage(
            key: state.pageKey,
            child: NotificationsScreen(initialCategory: initialCategory),
          );
        },
      ),
      GoRoute(
        path: '/audit-logs',
        builder: (context, state) => const AuditLogsScreen(),
      ),
      GoRoute(
        path: '/warehouse-intelligence',
        builder: (context, state) => const WarehouseIntelligenceScreen(),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const SettingsScreen(),
        ),
        routes: [
          GoRoute(
            path: 'change-password',
            builder: (context, state) => const ChangePasswordScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/users',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const ManageUsersGuard(child: UserListScreen()),
        ),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) =>
                const ManageUsersGuard(child: UserFormScreen()),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return ManageUsersGuard(child: UserFormScreen(userId: id));
            },
          ),
        ],
      ),
      GoRoute(
        path: '/categories',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const CategoryListScreen(),
        ),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => PermissionGuard(
              allowed: authProvider.canManageCategories,
              child: const CategoryFormScreen(),
            ),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return PermissionGuard(
                allowed: authProvider.canManageCategories,
                child: CategoryFormScreen(categoryId: id),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/warehouses',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const WarehouseListScreen(),
        ),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => PermissionGuard(
              allowed: authProvider.canManageWarehouses,
              child: const WarehouseFormScreen(),
            ),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return PermissionGuard(
                allowed: authProvider.canManageWarehouses,
                child: WarehouseFormScreen(warehouseId: id),
              );
            },
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return WarehouseDetailScreen(warehouseId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/movements/in',
        builder: (context, state) =>
            const MovementGuard(child: StockInFormScreen()),
      ),
      GoRoute(
        path: '/movements/out',
        builder: (context, state) =>
            const MovementGuard(child: StockOutFormScreen()),
      ),
      GoRoute(
        path: '/movements/transfer',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return TransferGuard(
            child: StockTransferFormScreen(
              prefilledSourceWarehouseId: int.tryParse(q['sourceWarehouseId'] ?? ''),
              prefilledDestinationWarehouseId: int.tryParse(q['destWarehouseId'] ?? ''),
              prefilledProductId: int.tryParse(q['productId'] ?? ''),
              prefilledQuantity: int.tryParse(q['quantity'] ?? ''),
            ),
          );
        },
      ),
      GoRoute(
        path: '/movements/adjustment',
        builder: (context, state) => const MovementGuard(
          requireAdjustment: true,
          child: StockAdjustmentFormScreen(),
        ),
      ),
      GoRoute(
        path: '/movements/history',
        pageBuilder: (context, state) => fadeSlidePage(
          key: state.pageKey,
          child: const MovementHistoryScreen(),
        ),
      ),
      GoRoute(
        path: '/scanner/barcode',
        builder: (context, state) => PermissionGuard(
          allowed: authProvider.canUseScanner,
          child: const BarcodeScannerScreen(),
        ),
      ),
    ],
  );
}
