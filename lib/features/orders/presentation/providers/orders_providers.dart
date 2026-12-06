import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/orders_remote_data_source.dart';
import '../../data/repositories/orders_repository_impl.dart';
import '../../domain/entities/order_summary.dart';
import '../../domain/repositories/orders_repository.dart';
import '../../domain/usecases/get_orders.dart';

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
