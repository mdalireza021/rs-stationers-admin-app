import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/category_detail.dart';
import '../../domain/entities/category_summary.dart';
import '../../domain/repositories/categories_repository.dart';
import '../datasources/categories_remote_data_source.dart';

class CategoriesRepositoryImpl implements CategoriesRepository {
  CategoriesRepositoryImpl(this._remote);
  final CategoriesRemoteDataSource _remote;

  @override
  Future<Result<List<CategorySummary>>> getCategories() =>
      guard(() => _remote.getCategories());

  @override
  Future<Result<CategoryDetail>> getCategory(int id) =>
      guard(() => _remote.getCategory(id));

  @override
  Future<Result<CategoryDetail>> saveCategory(int? id, CategoryInput input) =>
      guard(() => _remote.saveCategory(id, input));

  @override
  Future<Result<void>> deleteCategory(int id) =>
      guard(() => _remote.deleteCategory(id));
}
