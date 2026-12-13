import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/shipping_remote_data_source.dart';
import '../../data/repositories/shipping_repository_impl.dart';
import '../../domain/entities/shipping_district.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../../domain/usecases/shipping_use_cases.dart';

final shippingRepositoryProvider = Provider<ShippingRepository>(
  (ref) =>
      ShippingRepositoryImpl(ShippingRemoteDataSource(ref.watch(dioProvider))),
);

final getShippingMethodsUseCaseProvider = Provider(
  (ref) => GetShippingMethodsUseCase(ref.watch(shippingRepositoryProvider)),
);
final getShippingMethodUseCaseProvider = Provider(
  (ref) => GetShippingMethodUseCase(ref.watch(shippingRepositoryProvider)),
);
final saveShippingMethodUseCaseProvider = Provider(
  (ref) => SaveShippingMethodUseCase(ref.watch(shippingRepositoryProvider)),
);
final setShippingMethodActiveUseCaseProvider = Provider(
  (ref) =>
      SetShippingMethodActiveUseCase(ref.watch(shippingRepositoryProvider)),
);
final changeChargeUseCaseProvider = Provider(
  (ref) => ChangeChargeUseCase(ref.watch(shippingRepositoryProvider)),
);
final getPriceHistoryUseCaseProvider = Provider(
  (ref) => GetPriceHistoryUseCase(ref.watch(shippingRepositoryProvider)),
);
final archiveShippingMethodUseCaseProvider = Provider(
  (ref) => ArchiveShippingMethodUseCase(ref.watch(shippingRepositoryProvider)),
);
final getShippingDistrictsUseCaseProvider = Provider(
  (ref) => GetShippingDistrictsUseCase(ref.watch(shippingRepositoryProvider)),
);
final assignDistrictsUseCaseProvider = Provider(
  (ref) => AssignDistrictsUseCase(ref.watch(shippingRepositoryProvider)),
);
final removeDistrictMethodUseCaseProvider = Provider(
  (ref) => RemoveDistrictMethodUseCase(ref.watch(shippingRepositoryProvider)),
);

/// The methods; the argument includes the archived ones.
final shippingMethodsProvider = FutureProvider.autoDispose
    .family<List<ShippingMethod>, bool>(
      (ref, includeArchived) async =>
          (await ref.watch(getShippingMethodsUseCaseProvider)(includeArchived))
              .getOrThrow(),
    );

final shippingMethodProvider = FutureProvider.autoDispose
    .family<ShippingMethod, int>(
      (ref, id) async =>
          (await ref.watch(getShippingMethodUseCaseProvider)(id)).getOrThrow(),
    );

final priceHistoryProvider = FutureProvider.autoDispose
    .family<List<PriceChange>, int>(
      (ref, id) async =>
          (await ref.watch(getPriceHistoryUseCaseProvider)(id)).getOrThrow(),
    );

/// Every district with its method, published or not.
final shippingDistrictsProvider =
    FutureProvider.autoDispose<List<ShippingDistrict>>(
      (ref) async =>
          (await ref.watch(getShippingDistrictsUseCaseProvider)(false))
              .getOrThrow(),
    );

/// Published districts without a method: customers there cannot order.
final unmappedDistrictsProvider =
    FutureProvider.autoDispose<List<ShippingDistrict>>(
      (ref) async => [
        for (final d in (await ref.watch(getShippingDistrictsUseCaseProvider)(
          true,
        )).getOrThrow())
          if (d.published) d,
      ],
    );

/// Reloads everything about shipping: a change to one method or district
/// shows up in the lists, counts and warnings of the others.
void invalidateShipping(WidgetRef ref) {
  ref.invalidate(shippingMethodsProvider);
  ref.invalidate(shippingMethodProvider);
  ref.invalidate(priceHistoryProvider);
  ref.invalidate(shippingDistrictsProvider);
  ref.invalidate(unmappedDistrictsProvider);
}
