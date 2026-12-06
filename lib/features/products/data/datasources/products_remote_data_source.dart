import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/product_detail.dart';
import '../models/product_detail_model.dart';
import '../models/product_summary_model.dart';

class ProductsRemoteDataSource {
  ProductsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<ProductSummaryModel>> getProducts(ListParams params) async {
    final res = await _dio.get(
      '/admin/products',
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      ProductSummaryModel.fromJson,
    );
  }

  Future<ProductDetail> getProduct(int id) async => productDetailFromJson(
    unwrap(await _dio.get('/admin/products/$id')) as Map<String, dynamic>,
  );

  Future<ProductDetail> saveProduct(int? id, ProductInput input) async {
    final body = productInputToJson(input);
    final res = id == null
        ? await _dio.post('/admin/products', data: body)
        : await _dio.put('/admin/products/$id', data: body);
    return productDetailFromJson(unwrap(res) as Map<String, dynamic>);
  }

  Future<void> deleteProduct(int id) async =>
      unwrap(await _dio.delete('/admin/products/$id'));

  Future<void> setPublished(int id, bool published) async => unwrap(
    await _dio.put(
      '/admin/products/$id/published',
      data: {'published': published},
    ),
  );

  Future<void> setStock(int id, int quantity) async => unwrap(
    await _dio.put(
      '/admin/products/$id/stock',
      data: {'stockQuantity': quantity},
    ),
  );
}
