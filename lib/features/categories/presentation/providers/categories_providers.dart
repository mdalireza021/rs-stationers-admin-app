import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/categories_remote_data_source.dart';
import '../../data/repositories/categories_repository_impl.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/repositories/categories_repository.dart';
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
      (ref) async => (await ref.watch(getCategoriesUseCaseProvider)(
        const NoParams(),
      )).getOrThrow(),
    );
