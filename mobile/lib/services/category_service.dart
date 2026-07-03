import '../core/network/api_client.dart';
import '../models/category_model.dart';

class CategoryService {
  final ApiClient _apiClient;

  CategoryService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<CategoryModel>> getCategories() async {
    final response = await _apiClient.get<List<CategoryModel>>(
      '/categories',
      fromJson: (json) => (json as List)
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<CategoryModel> getCategoryById(int id) async {
    final response = await _apiClient.get<CategoryModel>(
      '/categories/$id',
      fromJson: (json) => CategoryModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<CategoryModel> createCategory({
    required String name,
    String? description,
    bool active = true,
  }) async {
    final response = await _apiClient.post<CategoryModel>(
      '/categories',
      data: {
        'name': name,
        'description': description,
        'active': active,
      },
      fromJson: (json) => CategoryModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<CategoryModel> updateCategory({
    required int id,
    required String name,
    String? description,
    bool active = true,
  }) async {
    final response = await _apiClient.put<CategoryModel>(
      '/categories/$id',
      data: {
        'name': name,
        'description': description,
        'active': active,
      },
      fromJson: (json) => CategoryModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<void> deleteCategory(int id) async {
    await _apiClient.delete<void>(
      '/categories/$id',
    );
  }
}
