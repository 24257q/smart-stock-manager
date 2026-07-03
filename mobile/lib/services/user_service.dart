import '../core/network/api_client.dart';
import '../models/user_model.dart';

class UserService {
  final ApiClient _apiClient;

  UserService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<UserModel>> getUsers() async {
    final response = await _apiClient.get<List<UserModel>>(
      '/users',
      fromJson: (json) => (json as List)
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<UserModel> getUserById(int id) async {
    final response = await _apiClient.get<UserModel>(
      '/users/$id',
      fromJson: (json) => UserModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<UserModel> createUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role,
    bool active = true,
  }) async {
    final response = await _apiClient.post<UserModel>(
      '/users',
      data: {
        'email': email.trim(),
        'password': password,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'role': role,
        'active': active,
      },
      fromJson: (json) => UserModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<UserModel> updateUser({
    required int id,
    required String email,
    required String firstName,
    required String lastName,
    required String role,
    required bool active,
    String? password,
  }) async {
    final data = <String, dynamic>{
      'email': email.trim(),
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'role': role,
      'active': active,
    };
    if (password != null && password.isNotEmpty) {
      data['password'] = password;
    }

    final response = await _apiClient.put<UserModel>(
      '/users/$id',
      data: data,
      fromJson: (json) => UserModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<void> deleteUser(int id) async {
    await _apiClient.delete<void>('/users/$id');
  }
}
