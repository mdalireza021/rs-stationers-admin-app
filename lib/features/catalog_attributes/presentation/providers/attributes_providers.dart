import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/attributes_remote_data_source.dart';
import '../../data/repositories/attributes_repository_impl.dart';
import '../../domain/entities/attribute.dart';
import '../../domain/repositories/attributes_repository.dart';

final attributesRepositoryProvider = Provider<AttributesRepository>(
  (ref) => AttributesRepositoryImpl(
    AttributesRemoteDataSource(ref.watch(dioProvider)),
  ),
);

class _AttributesController extends PagedController<Attribute> {
  @override
  Future<Paged<Attribute>> fetch(ListParams params) async =>
      (await ref.read(attributesRepositoryProvider).list(params)).getOrThrow();
}

final attributesListProvider =
    AsyncNotifierProvider<PagedController<Attribute>, PagedState<Attribute>>(
      _AttributesController.new,
    );

final attributeProvider = FutureProvider.autoDispose.family<Attribute, int>(
  (ref, id) async =>
      (await ref.watch(attributesRepositoryProvider).get(id)).getOrThrow(),
);

final categoryAttributesProvider = FutureProvider.autoDispose
    .family<List<CategoryAttribute>, int>(
      (ref, categoryId) async =>
          (await ref
                  .watch(attributesRepositoryProvider)
                  .forCategory(categoryId))
              .getOrThrow(),
    );
