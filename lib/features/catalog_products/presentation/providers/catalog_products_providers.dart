import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../catalog_attributes/domain/entities/attribute.dart';
import '../../../catalog_attributes/presentation/providers/attributes_providers.dart';
import '../../data/datasources/catalog_products_remote_data_source.dart';
import '../../data/repositories/catalog_products_repository_impl.dart';
import '../../domain/entities/catalog_product.dart';
import '../../domain/repositories/catalog_products_repository.dart';

final catalogProductsRepositoryProvider = Provider<CatalogProductsRepository>(
  (ref) => CatalogProductsRepositoryImpl(
    CatalogProductsRemoteDataSource(ref.watch(dioProvider)),
  ),
);

class _ProductsController extends PagedController<CatalogProductSummary> {
  @override
  Future<Paged<CatalogProductSummary>> fetch(ListParams params) async =>
      (await ref.read(catalogProductsRepositoryProvider).list(params))
          .getOrThrow();
}

final catalogProductsListProvider =
    AsyncNotifierProvider<
      PagedController<CatalogProductSummary>,
      PagedState<CatalogProductSummary>
    >(_ProductsController.new);

final catalogProductProvider = FutureProvider.autoDispose
    .family<CatalogProduct, int>(
      (ref, id) async =>
          (await ref.watch(catalogProductsRepositoryProvider).get(id))
              .getOrThrow(),
    );

final specificationsProvider = FutureProvider.autoDispose
    .family<List<Specification>, int>(
      (ref, productId) async =>
          (await ref
                  .watch(catalogProductsRepositoryProvider)
                  .specifications(productId))
              .getOrThrow(),
    );

final catalogImagesProvider = FutureProvider.autoDispose
    .family<List<CatalogImage>, ImageOwner>(
      (ref, owner) async =>
          (await ref.watch(catalogProductsRepositoryProvider).images(owner))
              .getOrThrow(),
    );

/// What the categories of a product offer, one entry per attribute. An
/// attribute required by any of them is required.
final productAttributesProvider = FutureProvider.autoDispose
    .family<List<CategoryAttribute>, int>((ref, productId) async {
      final product = await ref.watch(catalogProductProvider(productId).future);
      final byId = <int, CategoryAttribute>{};
      for (final categoryId in product.categoryIds) {
        final list = await ref.watch(
          categoryAttributesProvider(categoryId).future,
        );
        for (final a in list) {
          final known = byId[a.attribute.id!];
          if (known == null || (a.isRequired && !known.isRequired)) {
            byId[a.attribute.id!] = a;
          }
        }
      }
      return byId.values.toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    });
