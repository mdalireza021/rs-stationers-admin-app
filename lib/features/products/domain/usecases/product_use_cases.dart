import '../../../../core/result.dart';
import '../entities/product_detail.dart';
import '../repositories/products_repository.dart';

class GetProductUseCase implements UseCase<ProductDetail, int> {
  GetProductUseCase(this._repo);
  final ProductsRepository _repo;

  @override
  Future<Result<ProductDetail>> call(int id) => _repo.getProduct(id);
}

class SaveProductParams {
  const SaveProductParams(this.input, {this.id});

  /// Null creates a new product.
  final int? id;
  final ProductInput input;
}

class SaveProductUseCase implements UseCase<ProductDetail, SaveProductParams> {
  SaveProductUseCase(this._repo);
  final ProductsRepository _repo;

  @override
  Future<Result<ProductDetail>> call(SaveProductParams p) =>
      _repo.saveProduct(p.id, p.input);
}

class DeleteProductUseCase implements UseCase<void, int> {
  DeleteProductUseCase(this._repo);
  final ProductsRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteProduct(id);
}

class SetProductPublishedParams {
  const SetProductPublishedParams(this.id, this.published);
  final int id;
  final bool published;
}

class SetProductPublishedUseCase
    implements UseCase<void, SetProductPublishedParams> {
  SetProductPublishedUseCase(this._repo);
  final ProductsRepository _repo;

  @override
  Future<Result<void>> call(SetProductPublishedParams p) =>
      _repo.setPublished(p.id, p.published);
}

class SetProductStockParams {
  const SetProductStockParams(this.id, this.quantity);
  final int id;
  final int quantity;
}

class SetProductStockUseCase implements UseCase<void, SetProductStockParams> {
  SetProductStockUseCase(this._repo);
  final ProductsRepository _repo;

  @override
  Future<Result<void>> call(SetProductStockParams p) =>
      _repo.setStock(p.id, p.quantity);
}
