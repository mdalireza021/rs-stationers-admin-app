import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/orders/data/models/order_summary_model.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_detail.dart';
import 'package:rs_sta_admin_app/features/orders/domain/entities/order_summary.dart';
import 'package:rs_sta_admin_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:rs_sta_admin_app/features/orders/domain/usecases/get_orders.dart';
import 'package:rs_sta_admin_app/features/orders/presentation/providers/orders_providers.dart';

OrderSummary _order(int id) => OrderSummaryModel.fromJson({
  'orderId': id,
  'customOrderNumber': 'RS-$id',
  'customerId': 5,
  'customerName': 'Jane Doe',
  'customerEmail': null,
  'phone': '+8801700000000',
  'orderStatus': 'Pending',
  'paymentStatus': 'Pending',
  'shippingStatus': 'NotYetShipped',
  'itemCount': 3,
  'orderTotal': 2960,
  'createdAt': '2026-01-01T00:00:00.000Z',
});

class _FakeRepo implements OrdersRepository {
  _FakeRepo(this.pages);
  final Map<int, Result<Paged<OrderSummary>>> pages;
  final calls = <ListParams>[];

  @override
  Future<Result<Paged<OrderSummary>>> getOrders(ListParams params) async {
    calls.add(params);
    return pages[params.page]!;
  }

  @override
  Future<Result<OrderDetail>> getOrder(int id) => throw UnimplementedError();

  @override
  Future<Result<OrderDetail>> runAction(int id, OrderAction action) =>
      throw UnimplementedError();

  @override
  Future<Result<OrderDetail>> addNote(
    int id,
    String note, {
    required bool displayToCustomer,
  }) => throw UnimplementedError();
}

Paged<OrderSummary> _page(int n, List<int> ids, int totalPages) => Paged(
  items: ids.map(_order).toList(),
  pageNumber: n,
  pageSize: 2,
  totalCount: 3,
  totalPages: totalPages,
);

void main() {
  test('model parses numbers and nullable fields', () {
    final o = _order(7);
    expect(o.orderTotal, 2960.0);
    expect(o.customerEmail, isNull);
    expect(o.createdAt, DateTime.utc(2026, 1, 1));
  });

  test('use case delegates to the repository', () async {
    final repo = _FakeRepo({
      1: Ok(_page(1, [1], 1)),
    });
    final r = await GetOrdersUseCase(repo)(const ListParams());
    expect((r as Ok<Paged<OrderSummary>>).value.items.single.orderId, 1);
  });

  test('controller loads the first page, then appends the next', () async {
    final repo = _FakeRepo({
      1: Ok(_page(1, [1, 2], 2)),
      2: Ok(_page(2, [3], 2)),
    });
    final c = ProviderContainer(
      overrides: [ordersRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);

    final first = await c.read(ordersControllerProvider.future);
    expect(first.items.map((o) => o.orderId), [1, 2]);
    expect(first.hasMore, isTrue);

    await c.read(ordersControllerProvider.notifier).loadMore();
    final all = c.read(ordersControllerProvider).requireValue;
    expect(all.items.map((o) => o.orderId), [1, 2, 3]);
    expect(all.hasMore, isFalse);
  });

  test('filters and search restart from page 1', () async {
    final repo = _FakeRepo({
      1: Ok(_page(1, [1], 1)),
    });
    final c = ProviderContainer(
      overrides: [ordersRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await c.read(ordersControllerProvider.future);

    final n = c.read(ordersControllerProvider.notifier);
    await n.setFilter('orderStatus', 'Pending');
    await n.search('RS-1');
    expect(repo.calls.last.page, 1);
    expect(repo.calls.last.toQuery(), containsPair('orderStatus', 'Pending'));
    expect(repo.calls.last.toQuery(), containsPair('q', 'RS-1'));
  });

  test('a failed first load becomes an error state with the Failure', () async {
    final repo = _FakeRepo({1: const Err(ForbiddenFailure())});
    final c = ProviderContainer(
      overrides: [ordersRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await expectLater(
      c.read(ordersControllerProvider.future),
      throwsA(isA<ForbiddenFailure>()),
    );
  });
}
