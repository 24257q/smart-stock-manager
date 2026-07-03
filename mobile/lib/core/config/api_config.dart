/// API base URL configuration.
///
/// - Windows / Linux desktop: `http://localhost:8080/api`
/// - Android emulator: use `http://10.0.2.2:8080/api`
/// - Physical phone on same Wi-Fi: use `http://<YOUR_PC_LOCAL_IP>:8080/api`
///
/// Manual testing: use a COMPANY_ADMIN account. SUPER_ADMIN list APIs require
/// `?companyId=` on the backend; the Flutter app does not send it yet.
class ApiConfig {
  static const String baseUrl = 'http://localhost:8080/api';
}
