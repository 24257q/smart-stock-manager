import '../core/network/api_client.dart';
import '../models/product_model.dart';

class ProductService {
  final ApiClient _apiClient;

  ProductService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<ProductModel>> getProducts() async {
    final response = await _apiClient.get<List<ProductModel>>(
      '/products',
      fromJson: (json) => (json as List)
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<ProductModel> getProductById(int id) async {
    final response = await _apiClient.get<ProductModel>(
      '/products/$id',
      fromJson: (json) => ProductModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<ProductModel> findByBarcode(String code) async {
    final response = await _apiClient.get<ProductModel>(
      '/products/barcode/$code',
      fromJson: (json) {
        final map = json as Map<String, dynamic>;
        // Backend ProductBarcodeResponse: { "product": {...}, "stocks": [...] }
        final productJson =
            map['product'] as Map<String, dynamic>? ?? map;
        return ProductModel.fromJson(productJson);
      },
    );
    return response.data!;
  }

  Future<ProductModel> createProduct({
    required int categoryId,
    required String name,
    required String reference,
    String? barcode,
    String? qrCode,
    double? price,
    int? minThreshold,
    String? unit,
    String? description,
    bool active = true,
  }) async {
    final response = await _apiClient.post<ProductModel>(
      '/products',
      data: {
        'categoryId': categoryId,
        'name': name,
        'reference': reference,
        'barcode': barcode,
        'qrCode': qrCode,
        'price': price,
        'minThreshold': minThreshold,
        'unit': unit,
        'description': description,
        'active': active,
      },
      fromJson: (json) => ProductModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<ProductModel> updateProduct({
    required int id,
    required int categoryId,
    required String name,
    required String reference,
    String? barcode,
    String? qrCode,
    double? price,
    int? minThreshold,
    String? unit,
    String? description,
    bool active = true,
  }) async {
    final response = await _apiClient.put<ProductModel>(
      '/products/$id',
      data: {
        'categoryId': categoryId,
        'name': name,
        'reference': reference,
        'barcode': barcode,
        'qrCode': qrCode,
        'price': price,
        'minThreshold': minThreshold,
        'unit': unit,
        'description': description,
        'active': active,
      },
      fromJson: (json) => ProductModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  Future<void> deleteProduct(int id) async {
    await _apiClient.delete<void>('/products/$id');
  }
}
