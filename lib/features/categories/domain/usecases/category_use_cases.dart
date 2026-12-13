import '../../../../core/result.dart';
import '../entities/category_detail.dart';
import '../repositories/categories_repository.dart';

class GetCategoryUseCase implements UseCase<CategoryDetail, int> {
  GetCategoryUseCase(this._repo);
  final CategoriesRepository _repo;

  @override
  Future<Result<CategoryDetail>> call(int id) => _repo.getCategory(id);
}

class SaveCategoryParams {
  const SaveCategoryParams(this.input, {this.id});

  /// Null creates a new category.
  final int? id;
  final CategoryInput input;
}

class SaveCategoryUseCase
    implements UseCase<CategoryDetail, SaveCategoryParams> {
  SaveCategoryUseCase(this._repo);
  final CategoriesRepository _repo;

  @override
  Future<Result<CategoryDetail>> call(SaveCategoryParams p) =>
      _repo.saveCategory(p.id, p.input);
}

class DeleteCategoryUseCase implements UseCase<void, int> {
  DeleteCategoryUseCase(this._repo);
  final CategoriesRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteCategory(id);
}
