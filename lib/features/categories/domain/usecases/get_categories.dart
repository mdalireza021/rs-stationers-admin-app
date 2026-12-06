import '../../../../core/result.dart';
import '../entities/category_summary.dart';
import '../repositories/categories_repository.dart';

class GetCategoriesUseCase implements UseCase<List<CategorySummary>, NoParams> {
  GetCategoriesUseCase(this._repo);
  final CategoriesRepository _repo;

  @override
  Future<Result<List<CategorySummary>>> call(NoParams params) =>
      _repo.getCategories();
}
