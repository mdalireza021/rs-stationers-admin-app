import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/settings_remote_data_source.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/store_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/usecases/store_settings_use_cases.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) =>
      SettingsRepositoryImpl(SettingsRemoteDataSource(ref.watch(dioProvider))),
);

final getStoreSettingsUseCaseProvider = Provider(
  (ref) => GetStoreSettingsUseCase(ref.watch(settingsRepositoryProvider)),
);

final saveStoreSettingsUseCaseProvider = Provider(
  (ref) => SaveStoreSettingsUseCase(ref.watch(settingsRepositoryProvider)),
);

final settingsDetailProvider = FutureProvider.autoDispose<StoreSettings>(
  (ref) async =>
      (await ref.watch(getStoreSettingsUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);
