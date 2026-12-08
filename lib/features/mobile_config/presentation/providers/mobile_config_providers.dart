import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/mobile_config_remote_data_source.dart';
import '../../data/repositories/mobile_config_repository_impl.dart';
import '../../domain/entities/mobile_config.dart';
import '../../domain/repositories/mobile_config_repository.dart';
import '../../domain/usecases/mobile_config_use_cases.dart';

final mobileConfigRepositoryProvider = Provider<MobileConfigRepository>(
  (ref) => MobileConfigRepositoryImpl(
    MobileConfigRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final loadMobileConfigUseCaseProvider = Provider(
  (ref) => LoadMobileConfigUseCase(ref.watch(mobileConfigRepositoryProvider)),
);

final saveMobileConfigUseCaseProvider = Provider(
  (ref) => SaveMobileConfigUseCase(ref.watch(mobileConfigRepositoryProvider)),
);

final mobileConfigProvider = FutureProvider.autoDispose<MobileConfig>(
  (ref) async =>
      (await ref.watch(loadMobileConfigUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);
