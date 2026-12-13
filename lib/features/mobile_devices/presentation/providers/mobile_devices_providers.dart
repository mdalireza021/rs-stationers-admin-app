import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/mobile_devices_remote_data_source.dart';
import '../../data/repositories/mobile_devices_repository_impl.dart';
import '../../domain/entities/mobile_device.dart';
import '../../domain/repositories/mobile_devices_repository.dart';
import '../../domain/usecases/mobile_device_use_cases.dart';

final mobileDevicesRepositoryProvider = Provider<MobileDevicesRepository>(
  (ref) => MobileDevicesRepositoryImpl(
    MobileDevicesRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getMobileDevicesUseCaseProvider = Provider(
  (ref) => GetMobileDevicesUseCase(ref.watch(mobileDevicesRepositoryProvider)),
);

final getMobileDeviceUseCaseProvider = Provider(
  (ref) => GetMobileDeviceUseCase(ref.watch(mobileDevicesRepositoryProvider)),
);

/// The filter that says which parameter the search box fills. It is for the app
/// only and is never sent.
const searchByKey = 'searchBy';

/// This list has no `q`: the search text goes in `email` or `subscriptionId`,
/// and any other unknown parameter is refused too.
ListParams mobileDeviceParams(ListParams params) {
  final extra = {...params.extra};
  final field = extra.remove(searchByKey) as String? ?? 'email';
  final text = params.query?.trim() ?? '';
  if (text.isNotEmpty) extra[field] = text;
  return ListParams(page: params.page, pageSize: params.pageSize, extra: extra);
}

class MobileDevicesController extends PagedController<MobileDevice> {
  @override
  Map<String, String> get initialFilters => const {searchByKey: 'email'};

  @override
  Future<Paged<MobileDevice>> fetch(ListParams params) async => (await ref.read(
    getMobileDevicesUseCaseProvider,
  )(mobileDeviceParams(params))).getOrThrow();
}

final mobileDevicesControllerProvider =
    AsyncNotifierProvider<MobileDevicesController, PagedState<MobileDevice>>(
      MobileDevicesController.new,
    );

final mobileDeviceProvider = FutureProvider.autoDispose
    .family<MobileDevice, int>(
      (ref, id) async =>
          (await ref.watch(getMobileDeviceUseCaseProvider)(id)).getOrThrow(),
    );
