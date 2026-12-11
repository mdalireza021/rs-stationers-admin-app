import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/attribute.dart';

abstract class AttributesRepository {
  Future<Result<Paged<Attribute>>> list(ListParams params);
  Future<Result<Attribute>> get(int id);

  /// Creates it with its options, or changes the name and unit of an existing
  /// one (the rest never changes).
  Future<Result<Attribute>> save(Attribute attribute);
  Future<Result<void>> delete(int id);

  /// Adds the option, or replaces it when it has an id.
  Future<Result<Attribute>> saveOption(int attributeId, AttributeOption option);
  Future<Result<Attribute>> deleteOption(int attributeId, int optionId);

  Future<Result<List<CategoryAttribute>>> forCategory(int categoryId);
  Future<Result<List<CategoryAttribute>>> assign(
    int categoryId,
    int attributeId, {
    required bool isRequired,
    required bool isFilterable,
    required int displayOrder,
  });
  Future<Result<List<CategoryAttribute>>> unassign(
    int categoryId,
    int attributeId,
  );
}
