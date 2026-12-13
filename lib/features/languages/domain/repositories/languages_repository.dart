import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/language.dart';

abstract class LanguagesRepository {
  /// Every language, active or not (a store holds at most 30).
  Future<Result<List<Language>>> list();
  Future<Result<Language>> get(int id);
  Future<Result<Language>> create(LanguageDraft draft);

  /// Changes only the fields in [changes].
  Future<Result<Language>> update(int id, Map<String, dynamic> changes);
  Future<Result<Language>> setActive(int id, bool isActive);
  Future<Result<Language>> makeDefault(int id);

  /// With [withTranslations] the labels and entity text go with it.
  Future<Result<void>> delete(int id, {bool withTranslations = false});

  Future<Result<Paged<LanguageResource>>> resources(
    int languageId, {
    ResourceStatus status = ResourceStatus.all,
    String search = '',
    int page = 1,
    int pageSize = 50,
  });
  Future<Result<SavedResource>> addResource(
    int languageId,
    String name,
    String value,
  );
  Future<Result<SavedResource>> updateResource(int resourceId, String value);
  Future<Result<BulkResult>> saveResources(
    int languageId,
    Map<String, String> values,
  );
  Future<Result<void>> deleteResource(int resourceId);

  Future<Result<EntityTranslation>> translation(TranslationKey key);

  /// [values] holds edited properties only; a null value removes it.
  Future<Result<EntityTranslation>> saveTranslation(
    TranslationKey key,
    Map<String, String?> values,
  );
  Future<Result<Paged<MissingTranslation>>> missing(
    MissingQuery query, {
    int page = 1,
    int pageSize = 50,
  });
}
