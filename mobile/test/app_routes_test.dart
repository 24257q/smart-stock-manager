import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/routing/app_routes.dart';
import 'package:mobile/models/app_role.dart';

void main() {
  group('AppRoutes.homeForRole', () {
    test('STOCK_TRANSPORTER goes to transporter home', () {
      expect(
        AppRoutes.homeForRole(AppRole.stockTransporter),
        AppRoutes.transporterHome,
      );
    });

    test('other roles go to dashboard', () {
      expect(AppRoutes.homeForRole(AppRole.companyAdmin), AppRoutes.dashboard);
      expect(AppRoutes.homeForRole(AppRole.stockManager), AppRoutes.dashboard);
      expect(AppRoutes.homeForRole(AppRole.inventoryEmployee), AppRoutes.dashboard);
      expect(AppRoutes.homeForRole(AppRole.auditor), AppRoutes.dashboard);
    });
  });

  group('AppRoutes.isTransporterAllowed', () {
    test('allows transporter routes', () {
      expect(AppRoutes.isTransporterAllowed('/transporter/deliveries'), isTrue);
      expect(AppRoutes.isTransporterAllowed('/transports/42'), isTrue);
      expect(AppRoutes.isTransporterAllowed('/settings'), isTrue);
      expect(AppRoutes.isTransporterAllowed('/settings/change-password'), isTrue);
    });

    test('blocks management routes', () {
      expect(AppRoutes.isTransporterAllowed('/dashboard'), isFalse);
      expect(AppRoutes.isTransporterAllowed('/stocks'), isFalse);
      expect(AppRoutes.isTransporterAllowed('/notifications'), isFalse);
      expect(AppRoutes.isTransporterAllowed('/products'), isFalse);
    });
  });
}
