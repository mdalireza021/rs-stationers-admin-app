import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/discounts_remote_data_source.dart';
import '../../data/repositories/discounts_repository_impl.dart';
import '../../domain/entities/discount_summary.dart';
import '../../domain/repositories/discounts_repository.dart';
import '../../domain/usecases/get_discounts.dart';

final discountsRepositoryProvider = Provider<DiscountsRepository>(
  (ref) => DiscountsRepositoryImpl(
    DiscountsRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getDiscountsUseCaseProvider = Provider(
  (ref) => GetDiscountsUseCase(ref.watch(discountsRepositoryProvider)),
);

class DiscountsController extends PagedController<DiscountSummary> {
  @override
  Future<Paged<DiscountSummary>> fetch(ListParams params) async =>
      (await ref.read(getDiscountsUseCaseProvider)(params)).getOrThrow();
}

final discountsControllerProvider =
    AsyncNotifierProvider<DiscountsController, PagedState<DiscountSummary>>(
      DiscountsController.new,
    );
