import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/attribute.dart';
import '../../domain/repositories/attributes_repository.dart';
import '../datasources/attributes_remote_data_source.dart';

class AttributesRepositoryImpl implements AttributesRepository {
  AttributesRepositoryImpl(this._remote);
  final AttributesRemoteDataSource _remote;

  @override
  Future<Result<Paged<Attribute>>> list(ListParams params) =>
      guard(() => _remote.list(params));

  @override
  Future<Result<Attribute>> get(int id) => guard(() => _remote.get(id));

  @override
  Future<Result<Attribute>> save(Attribute attribute) =>
      guard(() => _remote.save(attribute));

  @override
  Future<Result<void>> delete(int id) => guard(() => _remote.delete(id));

  @override
  Future<Result<Attribute>> saveOption(
    int attributeId,
    AttributeOption option,
  ) => guard(() => _remote.saveOption(attributeId, option));

  @override
  Future<Result<Attribute>> deleteOption(int attributeId, int optionId) =>
      guard(() => _remote.deleteOption(attributeId, optionId));

  @override
  Future<Result<List<CategoryAttribute>>> forCategory(int categoryId) =>
      guard(() => _remote.forCategory(categoryId));

  @override
  Future<Result<List<CategoryAttribute>>> assign(
    int categoryId,
    int attributeId, {
    required bool isRequired,
    required bool isFilterable,
    required int displayOrder,
  }) => guard(
    () => _remote.assign(
      categoryId,
      attributeId,
      isRequired: isRequired,
      isFilterable: isFilterable,
      displayOrder: displayOrder,
    ),
  );

  @override
  Future<Result<List<CategoryAttribute>>> unassign(
    int categoryId,
    int attributeId,
  ) => guard(() => _remote.unassign(categoryId, attributeId));
}
