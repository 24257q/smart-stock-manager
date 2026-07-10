import 'package:flutter/foundation.dart';

import '../core/auth/role_permissions.dart';
import '../core/network/api_exception.dart';
import '../models/app_role.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  UserModel? currentUser;
  bool isLoading = false;
  String? errorMessage;

  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  bool get isAuthenticated => currentUser != null;

  RolePermissions get _permissions => RolePermissions(currentUser?.appRole);

  bool get isSuperAdmin => _permissions.isSuperAdmin;

  bool get isCompanyAdmin => _permissions.isCompanyAdmin;

  bool get isStockManager => _permissions.isStockManager;

  bool get isInventoryEmployee => _permissions.isInventoryEmployee;

  bool get isStockTransporter => _permissions.isStockTransporter;

  bool get isAuditor => _permissions.isAuditor;

  bool get isReadOnly => _permissions.isReadOnly;

  bool get canManageUsers => _permissions.canManageUsers;

  bool get canManageProducts => _permissions.canManageProducts;

  bool get canManageCategories => _permissions.canManageCategories;

  bool get canManageWarehouses => _permissions.canManageWarehouses;

  bool get canPerformStockMovements => _permissions.canPerformStockMovements;

  bool get canPerformTransfers => _permissions.canPerformTransfers;

  bool get canAdjustStock => _permissions.canAdjustStock;

  bool get canViewAlerts => _permissions.canViewAlerts;

  bool get canViewForecast => _permissions.canViewForecast;

  bool get canUseScanner => _permissions.canUseScanner;

  /// SUPER_ADMIN is not supported in the Flutter app (backend list APIs need
  /// `?companyId=`). Use a COMPANY_ADMIN account for manual testing.
  static const String _superAdminUnsupportedMessage =
      'Le compte SUPER_ADMIN n\'est pas pris en charge dans l\'application. '
      'Utilisez un compte COMPANY_ADMIN pour les tests.';

  bool _rejectSuperAdmin(UserModel user) {
    if (user.appRole != AppRole.superAdmin) return false;
    currentUser = null;
    errorMessage = _superAdminUnsupportedMessage;
    return true;
  }

  Future<void> login(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.login(email, password);
      if (_rejectSuperAdmin(result.user)) {
        await _authService.logout();
      } else {
        currentUser = result.user;
        errorMessage = null;
      }
    } on ApiException catch (e) {
      currentUser = null;
      errorMessage = e.message;
    } catch (_) {
      currentUser = null;
      errorMessage = 'Erreur de connexion inattendue';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> checkAuth() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.me();
      if (_rejectSuperAdmin(user)) {
        await _authService.logout();
        return false;
      }
      currentUser = user;
      return true;
    } on ApiException {
      currentUser = null;
      await _authService.logout();
      return false;
    } catch (_) {
      currentUser = null;
      await _authService.logout();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    currentUser = null;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _authService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
