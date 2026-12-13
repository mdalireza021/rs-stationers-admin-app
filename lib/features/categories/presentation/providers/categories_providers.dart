import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/categories_remote_data_source.dart';
import '../../data/repositories/categories_repository_impl.dart';
import '../../domain/entities/category_detail.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/repositories/categories_repository.dart';
import '../../domain/usecases/category_use_cases.dart';
import '../../domain/usecases/get_categories.dart';

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepositoryImpl(
    CategoriesRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getCategoriesUseCaseProvider = Provider(
  (ref) => GetCategoriesUseCase(ref.watch(categoriesRepositoryProvider)),
);

final categoriesListProvider =
    FutureProvider.autoDispose<List<CategorySummary>>(
      (ref) async =>
          (await ref.watch(getCategoriesUseCaseProvider)(const NoParams()))
              .getOrThrow(),
    );

final getCategoryUseCaseProvider = Provider(
  (ref) => GetCategoryUseCase(ref.watch(categoriesRepositoryProvider)),
);
final saveCategoryUseCaseProvider = Provider(
  (ref) => SaveCategoryUseCase(ref.watch(categoriesRepositoryProvider)),
);
final deleteCategoryUseCaseProvider = Provider(
  (ref) => DeleteCategoryUseCase(ref.watch(categoriesRepositoryProvider)),
);

final categoryDetailProvider = FutureProvider.autoDispose
    .family<CategoryDetail, int>(
      (ref, id) async =>
          (await ref.watch(getCategoryUseCaseProvider)(id)).getOrThrow(),
    );
