import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/widget_zones_remote_data_source.dart';
import '../../data/repositories/widget_zones_repository_impl.dart';
import '../../domain/entities/widget_zone.dart';
import '../../domain/repositories/widget_zones_repository.dart';

final widgetZonesRepositoryProvider = Provider<WidgetZonesRepository>(
  (ref) => WidgetZonesRepositoryImpl(
    WidgetZonesRemoteDataSource(ref.watch(dioProvider)),
  ),
);

/// Every zone, in display order. There are at most 50, so the screen holds
/// them all and filters on the device.
final widgetZonesProvider = FutureProvider.autoDispose<List<WidgetZone>>(
  (ref) async =>
      (await ref.watch(widgetZonesRepositoryProvider).list()).getOrThrow(),
);

final widgetZoneProvider = FutureProvider.autoDispose.family<WidgetZone, int>(
  (ref, id) async =>
      (await ref.watch(widgetZonesRepositoryProvider).get(id)).getOrThrow(),
);

/// A zone's products in display order.
final zoneProductsProvider = FutureProvider.autoDispose
    .family<List<ZoneProduct>, int>(
      (ref, id) async =>
          (await ref.watch(widgetZonesRepositoryProvider).products(id))
              .getOrThrow(),
    );

/// After any change to a zone: the list and, with [id], the zone's own data.
void invalidateWidgetZones(WidgetRef ref, [int? id]) {
  ref.invalidate(widgetZonesProvider);
  if (id != null) {
    ref.invalidate(widgetZoneProvider(id));
    ref.invalidate(zoneProductsProvider(id));
  }
}
