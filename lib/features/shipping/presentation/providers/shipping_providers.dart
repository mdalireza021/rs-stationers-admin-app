import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/shipping_remote_data_source.dart';
import '../../data/repositories/shipping_repository_impl.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../../domain/usecases/get_shipping_methods.dart';

final shippingRepositoryProvider = Provider<ShippingRepository>(
  (ref) =>
      ShippingRepositoryImpl(ShippingRemoteDataSource(ref.watch(dioProvider))),
);

final getShippingMethodsUseCaseProvider = Provider(
  (ref) => GetShippingMethodsUseCase(ref.watch(shippingRepositoryProvider)),
);

final shippingListProvider = FutureProvider.autoDispose<List<ShippingMethod>>(
  (ref) async =>
      (await ref.watch(getShippingMethodsUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);
