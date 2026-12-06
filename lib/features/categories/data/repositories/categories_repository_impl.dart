import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/repositories/categories_repository.dart';
import '../datasources/categories_remote_data_source.dart';

class CategoriesRepositoryImpl implements CategoriesRepository {
  CategoriesRepositoryImpl(this._remote);
  final CategoriesRemoteDataSource _remote;

  @override
  Future<Result<List<CategorySummary>>> getCategories() =>
      guard(() => _remote.getCategories());
}
