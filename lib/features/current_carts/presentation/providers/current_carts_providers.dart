import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/current_carts_remote_data_source.dart';
import '../../data/repositories/current_carts_repository_impl.dart';
import '../../domain/entities/cart_summary.dart';
import '../../domain/repositories/current_carts_repository.dart';
import '../../domain/usecases/get_carts.dart';

final currentCartsRepositoryProvider = Provider<CurrentCartsRepository>(
  (ref) => CurrentCartsRepositoryImpl(
    CurrentCartsRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getCartsUseCaseProvider = Provider(
  (ref) => GetCartsUseCase(ref.watch(currentCartsRepositoryProvider)),
);

class CurrentCartsController extends PagedController<CartSummary> {
  @override
  Map<String, String> get initialFilters => const {
    'shoppingCartType': 'ShoppingCart',
  };

  @override
  Future<Paged<CartSummary>> fetch(ListParams params) async =>
      (await ref.read(getCartsUseCaseProvider)(params)).getOrThrow();
}

final currentCartsControllerProvider =
    AsyncNotifierProvider<CurrentCartsController, PagedState<CartSummary>>(
      CurrentCartsController.new,
    );
