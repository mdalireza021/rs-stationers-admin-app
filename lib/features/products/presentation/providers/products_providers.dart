import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/products_remote_data_source.dart';
import '../../data/repositories/products_repository_impl.dart';
import '../../domain/entities/product_detail.dart';
import '../../domain/entities/product_summary.dart';
import '../../domain/repositories/products_repository.dart';
import '../../domain/usecases/get_products.dart';
import '../../domain/usecases/product_use_cases.dart';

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

final getProductUseCaseProvider = Provider(
  (ref) => GetProductUseCase(ref.watch(productsRepositoryProvider)),
);
final saveProductUseCaseProvider = Provider(
  (ref) => SaveProductUseCase(ref.watch(productsRepositoryProvider)),
);
final deleteProductUseCaseProvider = Provider(
  (ref) => DeleteProductUseCase(ref.watch(productsRepositoryProvider)),
);
final setProductPublishedUseCaseProvider = Provider(
  (ref) => SetProductPublishedUseCase(ref.watch(productsRepositoryProvider)),
);
final setProductStockUseCaseProvider = Provider(
  (ref) => SetProductStockUseCase(ref.watch(productsRepositoryProvider)),
);

final productDetailProvider = FutureProvider.autoDispose
    .family<ProductDetail, int>(
      (ref, id) async =>
          (await ref.watch(getProductUseCaseProvider)(id)).getOrThrow(),
    );
