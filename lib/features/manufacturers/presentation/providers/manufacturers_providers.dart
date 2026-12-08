import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/manufacturers_remote_data_source.dart';
import '../../data/repositories/manufacturers_repository_impl.dart';
import '../../domain/entities/manufacturer_detail.dart';
import '../../domain/entities/manufacturer_summary.dart';
import '../../domain/repositories/manufacturers_repository.dart';
import '../../domain/usecases/get_manufacturers.dart';
import '../../domain/usecases/manufacturer_use_cases.dart';

final manufacturersRepositoryProvider = Provider<ManufacturersRepository>(
  (ref) => ManufacturersRepositoryImpl(
    ManufacturersRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getManufacturersUseCaseProvider = Provider(
  (ref) => GetManufacturersUseCase(ref.watch(manufacturersRepositoryProvider)),
);

final manufacturersListProvider =
    FutureProvider.autoDispose<List<ManufacturerSummary>>(
      (ref) async =>
          (await ref.watch(getManufacturersUseCaseProvider)(const NoParams()))
              .getOrThrow(),
    );

final getManufacturerUseCaseProvider = Provider(
  (ref) => GetManufacturerUseCase(ref.watch(manufacturersRepositoryProvider)),
);
final saveManufacturerUseCaseProvider = Provider(
  (ref) => SaveManufacturerUseCase(ref.watch(manufacturersRepositoryProvider)),
);
final deleteManufacturerUseCaseProvider = Provider(
  (ref) =>
      DeleteManufacturerUseCase(ref.watch(manufacturersRepositoryProvider)),
);

final manufacturerDetailProvider = FutureProvider.autoDispose
    .family<ManufacturerDetail, int>(
      (ref, id) async =>
          (await ref.watch(getManufacturerUseCaseProvider)(id)).getOrThrow(),
    );
