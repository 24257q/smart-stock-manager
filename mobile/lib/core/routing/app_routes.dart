import '../../models/app_role.dart';

/// Central route paths and role-based home navigation.
class AppRoutes {
  AppRoutes._();

  static const splash = '/splash';
  static const login = '/login';
  static const registerCompany = '/register-company';
  static const dashboard = '/dashboard';
  static const transporterHome = '/transporter/deliveries';
  static const settings = '/settings';

  /// Home route after login or session restore.
  static String homeForRole(AppRole? role) {
    if (role == AppRole.stockTransporter) {
      return transporterHome;
    }
    return dashboard;
  }

  /// Routes a STOCK_TRANSPORTER is allowed to access.
  static bool isTransporterAllowed(String location) {
    const allowedPrefixes = <String>[
      transporterHome,
      '/transports',
      settings,
      splash,
      login,
    ];
    return allowedPrefixes.any(
      (prefix) => location == prefix || location.startsWith('$prefix/'),
    );
  }
}
