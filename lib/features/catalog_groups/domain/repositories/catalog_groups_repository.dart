import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/catalog_group.dart';

abstract class CatalogGroupsRepository {
  Future<Result<Paged<CatalogGroup>>> list(GroupKind kind, ListParams params);

  /// Every one, for pickers.
  Future<Result<List<CatalogGroup>>> all(GroupKind kind);
  Future<Result<CatalogGroup>> get(GroupKind kind, int id);

  /// Creates it, or replaces it when it has an id.
  Future<Result<CatalogGroup>> save(GroupKind kind, CatalogGroup group);
  Future<Result<CatalogGroup>> setActive(GroupKind kind, int id, bool active);
  Future<Result<void>> delete(GroupKind kind, int id);
}
