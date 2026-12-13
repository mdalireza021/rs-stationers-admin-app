import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/language.dart';
import '../../domain/repositories/languages_repository.dart';
import '../datasources/languages_remote_data_source.dart';

class LanguagesRepositoryImpl implements LanguagesRepository {
  LanguagesRepositoryImpl(this._remote);
  final LanguagesRemoteDataSource _remote;

  @override
  Future<Result<List<Language>>> list() => guard(_remote.list);

  @override
  Future<Result<Language>> get(int id) => guard(() => _remote.get(id));

  @override
  Future<Result<Language>> create(LanguageDraft draft) =>
      guard(() => _remote.create(draft));

  @override
  Future<Result<Language>> update(int id, Map<String, dynamic> changes) =>
      guard(() => _remote.update(id, changes));

  @override
  Future<Result<Language>> setActive(int id, bool isActive) =>
      guard(() => _remote.setActive(id, isActive));

  @override
  Future<Result<Language>> makeDefault(int id) =>
      guard(() => _remote.makeDefault(id));

  @override
  Future<Result<void>> delete(int id, {bool withTranslations = false}) =>
      guard(() => _remote.delete(id, withTranslations: withTranslations));

  @override
  Future<Result<Paged<LanguageResource>>> resources(
    int languageId, {
    ResourceStatus status = ResourceStatus.all,
    String search = '',
    int page = 1,
    int pageSize = 50,
  }) => guard(
    () => _remote.resources(
      languageId,
      status: status,
      search: search,
      page: page,
      pageSize: pageSize,
    ),
  );

  @override
  Future<Result<SavedResource>> addResource(
    int languageId,
    String name,
    String value,
  ) => guard(() => _remote.addResource(languageId, name, value));

  @override
  Future<Result<SavedResource>> updateResource(int resourceId, String value) =>
      guard(() => _remote.updateResource(resourceId, value));

  @override
  Future<Result<BulkResult>> saveResources(
    int languageId,
    Map<String, String> values,
  ) => guard(() => _remote.saveResources(languageId, values));

  @override
  Future<Result<void>> deleteResource(int resourceId) =>
      guard(() => _remote.deleteResource(resourceId));

  @override
  Future<Result<EntityTranslation>> translation(TranslationKey key) =>
      guard(() => _remote.translation(key));

  @override
  Future<Result<EntityTranslation>> saveTranslation(
    TranslationKey key,
    Map<String, String?> values,
  ) => guard(() => _remote.saveTranslation(key, values));

  @override
  Future<Result<Paged<MissingTranslation>>> missing(
    MissingQuery query, {
    int page = 1,
    int pageSize = 50,
  }) => guard(() => _remote.missing(query, page: page, pageSize: pageSize));
}
