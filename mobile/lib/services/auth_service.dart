import '../core/network/api_client.dart';
import '../core/storage/token_storage.dart';
import '../models/user_model.dart';

class AuthResult {
  final String token;
  final UserModel user;

  const AuthResult({required this.token, required this.user});
}

class AuthService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  AuthService({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  Future<AuthResult> login(String email, String password) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'email': email,
        'password': password,
      },
      fromJson: (json) => json as Map<String, dynamic>,
    );

    final data = response.data!;
    final token = (data['accessToken'] ?? data['token']) as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    await _tokenStorage.saveToken(token);
    return AuthResult(token: token, user: user);
  }

  Future<UserModel> me() async {
    final response = await _apiClient.get<UserModel>(
      '/auth/me',
      fromJson: (json) => UserModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _apiClient.post<void>(
      '/auth/change-password',
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  /// Creates a company and its first [COMPANY_ADMIN]. Does not store JWT.
  Future<void> registerCompany({
    required String companyName,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    await _apiClient.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'companyName': companyName.trim(),
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim(),
        'password': password,
      },
      fromJson: (json) => json as Map<String, dynamic>,
    );
    // Backend may return accessToken in data — intentionally not persisted.
  }
}
