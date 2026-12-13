import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/address_settings_remote_data_source.dart';
import '../../data/repositories/address_settings_repository_impl.dart';
import '../../domain/entities/address_settings.dart';
import '../../domain/repositories/address_settings_repository.dart';
import '../../domain/usecases/address_settings_use_cases.dart';

final addressSettingsRepositoryProvider = Provider<AddressSettingsRepository>(
  (ref) => AddressSettingsRepositoryImpl(
    AddressSettingsRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final loadAddressSettingsUseCaseProvider = Provider(
  (ref) =>
      LoadAddressSettingsUseCase(ref.watch(addressSettingsRepositoryProvider)),
);

final saveAddressSettingsUseCaseProvider = Provider(
  (ref) =>
      SaveAddressSettingsUseCase(ref.watch(addressSettingsRepositoryProvider)),
);

/// The settings as the server holds them. The settings screen edits them and
/// the address forms read them to decide which fields to show and require.
final addressSettingsProvider = FutureProvider.autoDispose<AddressSettings>(
  (ref) async =>
      (await ref.watch(loadAddressSettingsUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);

/// The settings the address forms follow. An account without the
/// `ManageSettings` permission cannot read them, so it gets the server's
/// defaults; the server checks the address either way.
final addressFormSettingsProvider = FutureProvider.autoDispose<AddressSettings>(
  (ref) async {
    final r = await ref.watch(loadAddressSettingsUseCaseProvider)(
      const NoParams(),
    );
    return switch (r) {
      Ok(:final value) => value,
      Err(failure: ForbiddenFailure()) => AddressSettings.defaults,
      Err(:final failure) => throw failure,
    };
  },
);
