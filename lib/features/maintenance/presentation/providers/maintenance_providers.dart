import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/maintenance_remote_data_source.dart';
import '../../data/repositories/maintenance_repository_impl.dart';
import '../../domain/entities/system_info.dart';
import '../../domain/repositories/maintenance_repository.dart';
import '../../domain/usecases/get_system_info.dart';

final maintenanceRepositoryProvider = Provider<MaintenanceRepository>(
  (ref) => MaintenanceRepositoryImpl(
    MaintenanceRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getSystemInfoUseCaseProvider = Provider(
  (ref) => GetSystemInfoUseCase(ref.watch(maintenanceRepositoryProvider)),
);

final maintenanceDetailProvider = FutureProvider.autoDispose<SystemInfo>(
  (ref) async =>
      (await ref.watch(getSystemInfoUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);
