import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/inventory_remote_data_source.dart';
import '../../data/repositories/inventory_repository_impl.dart';
import '../../domain/entities/stock.dart';
import '../../domain/repositories/inventory_repository.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>(
  (ref) => InventoryRepositoryImpl(
    InventoryRemoteDataSource(ref.watch(dioProvider)),
  ),
);

class _StockController extends PagedController<Stock> {
  @override
  Future<Paged<Stock>> fetch(ListParams params) async {
    // "view" picks the endpoint; the low-stock one takes no status or sort.
    final low = params.extra['view'] == 'low';
    final extra = {...params.extra}..remove('view');
    if (low) {
      extra
        ..remove('status')
        ..remove('sortBy');
    }
    return (await ref
            .read(inventoryRepositoryProvider)
            .list(
              ListParams(
                page: params.page,
                pageSize: params.pageSize,
                query: params.query,
                extra: extra,
              ),
              lowOnly: low,
            ))
        .getOrThrow();
  }
}

final stockListProvider =
    AsyncNotifierProvider<PagedController<Stock>, PagedState<Stock>>(
      _StockController.new,
    );

class _ReservationsController extends PagedController<Reservation> {
  @override
  Future<Paged<Reservation>> fetch(ListParams params) async =>
      (await ref.read(inventoryRepositoryProvider).reservations(params))
          .getOrThrow();
}

final reservationsListProvider =
    AsyncNotifierProvider<
      PagedController<Reservation>,
      PagedState<Reservation>
    >(_ReservationsController.new);

final stockProvider = FutureProvider.autoDispose.family<Stock, int>(
  (ref, variantId) async =>
      (await ref.watch(inventoryRepositoryProvider).get(variantId))
          .getOrThrow(),
);

final movementsProvider = FutureProvider.autoDispose
    .family<Paged<StockMovement>, ({int variantId, int page})>(
      (ref, k) async =>
          (await ref
                  .watch(inventoryRepositoryProvider)
                  .movements(k.variantId, ListParams(page: k.page)))
              .getOrThrow(),
    );

final reservationProvider = FutureProvider.autoDispose.family<Reservation, int>(
  (ref, id) async =>
      (await ref.watch(inventoryRepositoryProvider).reservation(id))
          .getOrThrow(),
);
