import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/products_remote_data_source.dart';
import '../../data/repositories/products_repository_impl.dart';
import '../../domain/entities/product_summary.dart';
import '../../domain/repositories/products_repository.dart';
import '../../domain/usecases/get_products.dart';

final productsRepositoryProvider = Provider<ProductsRepository>(
  (ref) =>
      ProductsRepositoryImpl(ProductsRemoteDataSource(ref.watch(dioProvider))),
);

final getProductsUseCaseProvider = Provider(
  (ref) => GetProductsUseCase(ref.watch(productsRepositoryProvider)),
);

class ProductsController extends PagedController<ProductSummary> {
  @override
  Future<Paged<ProductSummary>> fetch(ListParams params) async =>
      (await ref.read(getProductsUseCaseProvider)(params)).getOrThrow();
}

final productsControllerProvider =
    AsyncNotifierProvider<ProductsController, PagedState<ProductSummary>>(
      ProductsController.new,
    );
