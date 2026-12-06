import '../../../../core/result.dart';
import '../entities/category_detail.dart';
import '../entities/category_summary.dart';

abstract class CategoriesRepository {
  Future<Result<List<CategorySummary>>> getCategories();
  Future<Result<CategoryDetail>> getCategory(int id);

  /// Creates the category, or replaces category [id] when given.
  Future<Result<CategoryDetail>> saveCategory(int? id, CategoryInput input);

  /// Its subcategories move up to its parent.
  Future<Result<void>> deleteCategory(int id);
}
