import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/variants_remote_data_source.dart';
import '../../data/repositories/variants_repository_impl.dart';
import '../../domain/entities/variant.dart';
import '../../domain/repositories/variants_repository.dart';

final variantsRepositoryProvider = Provider<VariantsRepository>(
  (ref) =>
      VariantsRepositoryImpl(VariantsRemoteDataSource(ref.watch(dioProvider))),
);

final variantsProvider = FutureProvider.autoDispose.family<List<Variant>, int>(
  (ref, productId) async =>
      (await ref.watch(variantsRepositoryProvider).list(productId))
          .getOrThrow(),
);

final variantProvider = FutureProvider.autoDispose
    .family<Variant, ({int productId, int variantId})>(
      (ref, k) async =>
          (await ref
                  .watch(variantsRepositoryProvider)
                  .get(k.productId, k.variantId))
              .getOrThrow(),
    );

final variantAxesProvider = FutureProvider.autoDispose
    .family<List<VariantAxis>, int>(
      (ref, productId) async =>
          (await ref.watch(variantsRepositoryProvider).axes(productId))
              .getOrThrow(),
    );

final variantPricesProvider = FutureProvider.autoDispose
    .family<List<VariantPrice>, int>(
      (ref, productId) async =>
          (await ref.watch(variantsRepositoryProvider).prices(productId))
              .getOrThrow(),
    );
