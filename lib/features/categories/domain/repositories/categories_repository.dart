import '../../../../core/result.dart';
import '../entities/category_summary.dart';

abstract class CategoriesRepository {
  Future<Result<List<CategorySummary>>> getCategories();
}
