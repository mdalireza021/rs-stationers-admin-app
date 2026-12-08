import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/shipping_remote_data_source.dart';
import '../../data/repositories/shipping_repository_impl.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/entities/shipping_rate.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../../domain/usecases/get_shipping_methods.dart';
import '../../domain/usecases/shipping_use_cases.dart';

final shippingRepositoryProvider = Provider<ShippingRepository>(
  (ref) =>
      ShippingRepositoryImpl(ShippingRemoteDataSource(ref.watch(dioProvider))),
);

final getShippingMethodsUseCaseProvider = Provider(
  (ref) => GetShippingMethodsUseCase(ref.watch(shippingRepositoryProvider)),
);
final saveShippingMethodUseCaseProvider = Provider(
  (ref) => SaveShippingMethodUseCase(ref.watch(shippingRepositoryProvider)),
);
final deleteShippingMethodUseCaseProvider = Provider(
  (ref) => DeleteShippingMethodUseCase(ref.watch(shippingRepositoryProvider)),
);
final getChargeTableUseCaseProvider = Provider(
  (ref) => GetChargeTableUseCase(ref.watch(shippingRepositoryProvider)),
);
final saveChargeUseCaseProvider = Provider(
  (ref) => SaveChargeUseCase(ref.watch(shippingRepositoryProvider)),
);
final deleteChargeUseCaseProvider = Provider(
  (ref) => DeleteChargeUseCase(ref.watch(shippingRepositoryProvider)),
);
final setDistrictChargesUseCaseProvider = Provider(
  (ref) => SetDistrictChargesUseCase(ref.watch(shippingRepositoryProvider)),
);

final shippingListProvider = FutureProvider.autoDispose<List<ShippingMethod>>(
  (ref) async =>
      (await ref.watch(getShippingMethodsUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);

/// Every charge of one shipping method.
final chargeTableProvider = FutureProvider.autoDispose.family<ChargeTable, int>(
  (ref, methodId) async =>
      (await ref.watch(getChargeTableUseCaseProvider)(methodId)).getOrThrow(),
);
