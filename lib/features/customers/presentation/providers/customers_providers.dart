import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/customers_remote_data_source.dart';
import '../../data/repositories/customers_repository_impl.dart';
import '../../domain/entities/customer_summary.dart';
import '../../domain/repositories/customers_repository.dart';
import '../../domain/entities/customer_detail.dart';
import '../../domain/usecases/customer_detail_use_cases.dart';
import '../../domain/usecases/get_customers.dart';

final customersRepositoryProvider = Provider<CustomersRepository>(
  (ref) => CustomersRepositoryImpl(
    CustomersRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getCustomersUseCaseProvider = Provider(
  (ref) => GetCustomersUseCase(ref.watch(customersRepositoryProvider)),
);

class CustomersController extends PagedController<CustomerSummary> {
  @override
  Future<Paged<CustomerSummary>> fetch(ListParams params) async =>
      (await ref.read(getCustomersUseCaseProvider)(params)).getOrThrow();
}

final customersControllerProvider =
    AsyncNotifierProvider<CustomersController, PagedState<CustomerSummary>>(
      CustomersController.new,
    );

final getCustomerUseCaseProvider = Provider(
  (ref) => GetCustomerUseCase(ref.watch(customersRepositoryProvider)),
);
final saveCustomerAddressUseCaseProvider = Provider(
  (ref) => SaveCustomerAddressUseCase(ref.watch(customersRepositoryProvider)),
);
final deleteCustomerAddressUseCaseProvider = Provider(
  (ref) => DeleteCustomerAddressUseCase(ref.watch(customersRepositoryProvider)),
);

final customerDetailProvider = FutureProvider.autoDispose
    .family<CustomerDetail, int>(
      (ref, id) async =>
          (await ref.watch(getCustomerUseCaseProvider)(id)).getOrThrow(),
    );
