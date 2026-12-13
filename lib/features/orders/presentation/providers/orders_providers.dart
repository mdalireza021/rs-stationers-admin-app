import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/files/files_providers.dart';
import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/orders_remote_data_source.dart';
import '../../data/repositories/orders_repository_impl.dart';
import '../../domain/entities/order_detail.dart';
import '../../domain/entities/order_summary.dart';
import '../../domain/repositories/orders_repository.dart';
import '../../domain/usecases/get_orders.dart';
import '../../domain/usecases/order_detail_use_cases.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepositoryImpl(OrdersRemoteDataSource(ref.watch(dioProvider))),
);

final getOrdersUseCaseProvider = Provider(
  (ref) => GetOrdersUseCase(ref.watch(ordersRepositoryProvider)),
);

class OrdersController extends PagedController<OrderSummary> {
  @override
  Future<Paged<OrderSummary>> fetch(ListParams params) async =>
      (await ref.read(getOrdersUseCaseProvider)(params)).getOrThrow();
}

final ordersControllerProvider =
    AsyncNotifierProvider<OrdersController, PagedState<OrderSummary>>(
      OrdersController.new,
    );

final getOrderUseCaseProvider = Provider(
  (ref) => GetOrderUseCase(ref.watch(ordersRepositoryProvider)),
);
final runOrderActionUseCaseProvider = Provider(
  (ref) => RunOrderActionUseCase(ref.watch(ordersRepositoryProvider)),
);
final addOrderNoteUseCaseProvider = Provider(
  (ref) => AddOrderNoteUseCase(ref.watch(ordersRepositoryProvider)),
);

final updateOrderAddressesUseCaseProvider = Provider(
  (ref) => UpdateOrderAddressesUseCase(ref.watch(ordersRepositoryProvider)),
);

final downloadInvoiceUseCaseProvider = Provider(
  (ref) => DownloadInvoiceUseCase(
    ref.watch(ordersRepositoryProvider),
    ref.watch(downloadStoreProvider),
  ),
);

final orderDetailProvider = FutureProvider.autoDispose.family<OrderDetail, int>(
  (ref, id) async =>
      (await ref.watch(getOrderUseCaseProvider)(id)).getOrThrow(),
);
