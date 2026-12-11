import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/catalog_group.dart';
import '../../domain/repositories/catalog_groups_repository.dart';
import '../datasources/catalog_groups_remote_data_source.dart';

class CatalogGroupsRepositoryImpl implements CatalogGroupsRepository {
  CatalogGroupsRepositoryImpl(this._remote);
  final CatalogGroupsRemoteDataSource _remote;

  @override
  Future<Result<Paged<CatalogGroup>>> list(GroupKind kind, ListParams p) =>
      guard(() => _remote.list(kind, p));

  @override
  Future<Result<List<CatalogGroup>>> all(GroupKind kind) =>
      guard(() => _remote.all(kind));

  @override
  Future<Result<CatalogGroup>> get(GroupKind kind, int id) =>
      guard(() => _remote.get(kind, id));

  @override
  Future<Result<CatalogGroup>> save(GroupKind kind, CatalogGroup group) =>
      guard(() => _remote.save(kind, group));

  @override
  Future<Result<CatalogGroup>> setActive(GroupKind kind, int id, bool active) =>
      guard(() => _remote.setActive(kind, id, active));

  @override
  Future<Result<void>> delete(GroupKind kind, int id) =>
      guard(() => _remote.delete(kind, id));
}
