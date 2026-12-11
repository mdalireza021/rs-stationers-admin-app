import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/catalog_groups_remote_data_source.dart';
import '../../data/repositories/catalog_groups_repository_impl.dart';
import '../../domain/entities/catalog_group.dart';
import '../../domain/repositories/catalog_groups_repository.dart';

final catalogGroupsRepositoryProvider = Provider<CatalogGroupsRepository>(
  (ref) => CatalogGroupsRepositoryImpl(
    CatalogGroupsRemoteDataSource(ref.watch(dioProvider)),
  ),
);

class _GroupsController extends PagedController<CatalogGroup> {
  _GroupsController(this.kind);
  final GroupKind kind;

  @override
  Future<Paged<CatalogGroup>> fetch(ListParams params) async =>
      (await ref.read(catalogGroupsRepositoryProvider).list(kind, params))
          .getOrThrow();
}

final _brandsListProvider =
    AsyncNotifierProvider<
      PagedController<CatalogGroup>,
      PagedState<CatalogGroup>
    >(() => _GroupsController(GroupKind.brand));
final _categoriesListProvider =
    AsyncNotifierProvider<
      PagedController<CatalogGroup>,
      PagedState<CatalogGroup>
    >(() => _GroupsController(GroupKind.category));

AsyncNotifierProvider<PagedController<CatalogGroup>, PagedState<CatalogGroup>>
catalogGroupListProvider(GroupKind kind) =>
    kind == GroupKind.brand ? _brandsListProvider : _categoriesListProvider;

/// Every brand or category, for pickers and parent names.
final allCatalogGroupsProvider = FutureProvider.autoDispose
    .family<List<CatalogGroup>, GroupKind>(
      (ref, kind) async =>
          (await ref.watch(catalogGroupsRepositoryProvider).all(kind))
              .getOrThrow(),
    );

final catalogGroupProvider = FutureProvider.autoDispose
    .family<CatalogGroup, ({GroupKind kind, int id})>(
      (ref, key) async =>
          (await ref
                  .watch(catalogGroupsRepositoryProvider)
                  .get(key.kind, key.id))
              .getOrThrow(),
    );

void invalidateCatalogGroups(WidgetRef ref, GroupKind kind) {
  ref.invalidate(catalogGroupListProvider(kind));
  ref.invalidate(allCatalogGroupsProvider(kind));
}
