/// A language of the store. Exactly one is the default; its text is the text
/// products, categories and other content were written in.
class Language {
  const Language({
    required this.languageId,
    required this.name,
    required this.nativeName,
    required this.languageCode,
    required this.locale,
    this.flagImageFileName,
    this.isRtl = false,
    this.isActive = false,
    this.isDefault = false,
    this.displayOrder = 0,
    this.resourceCount = 0,
    this.translatedResourceCount = 0,
    this.missingResourceCount = 0,
    this.translatedPropertyCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final int languageId;
  final String name, nativeName, languageCode, locale;
  final String? flagImageFileName;
  final bool isRtl, isActive, isDefault;
  final int displayOrder;
  final int resourceCount;
  final int translatedResourceCount;
  final int missingResourceCount;
  final int translatedPropertyCount;
  final DateTime? createdAt, updatedAt;

  /// Labels or entity text exist, so a delete needs `withTranslations`.
  bool get hasTranslations => resourceCount > 0 || translatedPropertyCount > 0;
}

/// The fields of a new language.
class LanguageDraft {
  const LanguageDraft({
    required this.name,
    required this.languageCode,
    this.nativeName,
    this.locale,
    this.flagImageFileName,
    this.isRtl = false,
    this.isActive = false,
    this.displayOrder = 0,
  });

  final String name, languageCode;
  final String? nativeName, locale, flagImageFileName;
  final bool isRtl, isActive;
  final int displayOrder;

  Map<String, dynamic> toCreateJson() => {
    'name': name,
    'languageCode': languageCode.toLowerCase(),
    if (nativeName != null) 'nativeName': nativeName,
    if (locale != null) 'locale': locale,
    if (flagImageFileName != null) 'flagImageFileName': flagImageFileName,
    'isRtl': isRtl,
    'isActive': isActive,
    'displayOrder': displayOrder,
  };

  /// Only what differs from [old]. The code, status and default are never
  /// sent: the server refuses them on update.
  Map<String, dynamic> changesFrom(Language old) => {
    if (name != old.name) 'name': name,
    if (nativeName != null && nativeName != old.nativeName)
      'nativeName': nativeName,
    if (locale != null && locale != old.locale) 'locale': locale,
    if (flagImageFileName != old.flagImageFileName)
      'flagImageFileName': flagImageFileName,
    if (isRtl != old.isRtl) 'isRtl': isRtl,
    if (displayOrder != old.displayOrder) 'displayOrder': displayOrder,
  };
}

enum ResourceStatus {
  all,
  translated,
  missing;

  String get label => switch (this) {
    all => 'All',
    translated => 'Translated',
    missing => 'Missing',
  };
}

/// One row of a language's label list: the default language's label with
/// this language's text, if any.
class LanguageResource {
  const LanguageResource({
    required this.resourceName,
    required this.defaultValue,
    this.resourceId,
    this.value,
  });

  final String resourceName, defaultValue;

  /// Null while the language has no label with this name.
  final int? resourceId;
  final String? value;

  bool get isTranslated => resourceId != null;
}

/// A label as saved.
class SavedResource {
  const SavedResource({
    required this.resourceId,
    required this.languageId,
    required this.resourceName,
    required this.resourceValue,
  });
  final int resourceId, languageId;
  final String resourceName, resourceValue;
}

class BulkResult {
  const BulkResult({required this.created, required this.updated});
  final int created, updated;
}

/// The kinds of entity with translatable text, and their properties.
enum TranslatableEntity {
  category('category', 'Category', ['name', 'description']),
  brand('brand', 'Brand', ['name', 'description']),
  product('product', 'Product', ['name', 'shortDescription', 'description']),
  topic('topic', 'Topic', ['title', 'body']),
  homeSlider('home_slider', 'Home slide', ['title']),
  widgetZone('widget_zone', 'Widget zone', ['name', 'description']);

  const TranslatableEntity(this.wire, this.label, this.properties);
  final String wire, label;
  final List<String> properties;

  static TranslatableEntity? fromWire(String? v) {
    for (final e in values) {
      if (e.wire == v) return e;
    }
    return null;
  }
}

/// A readable name for a property key (`shortDescription` → Short description).
String propertyLabel(String key) {
  final spaced = key.replaceAllMapped(
    RegExp(r'[A-Z]'),
    (m) => ' ${m[0]!.toLowerCase()}',
  );
  return spaced.isEmpty ? key : spaced[0].toUpperCase() + spaced.substring(1);
}

class TranslationProperty {
  const TranslationProperty({
    required this.property,
    required this.defaultValue,
    this.value,
  });
  final String property;
  final String? defaultValue, value;
}

class EntityTranslation {
  const EntityTranslation({
    required this.entityType,
    required this.entityId,
    required this.languageId,
    required this.properties,
  });
  final String entityType;
  final int entityId, languageId;
  final List<TranslationProperty> properties;
}

/// An entity whose [property] has text but no translation yet.
class MissingTranslation {
  const MissingTranslation({
    required this.entityId,
    required this.label,
    required this.defaultValue,
    required this.property,
  });
  final int entityId;
  final String label, property;
  final String? defaultValue;
}

/// What a translation list asks for.
class MissingQuery {
  const MissingQuery(this.entity, this.languageId, this.property);
  final TranslatableEntity entity;
  final int languageId;
  final String property;

  @override
  bool operator ==(Object other) =>
      other is MissingQuery &&
      other.entity == entity &&
      other.languageId == languageId &&
      other.property == property;

  @override
  int get hashCode => Object.hash(entity, languageId, property);
}

class ResourceQuery {
  const ResourceQuery(this.languageId, this.status, this.search);
  final int languageId;
  final ResourceStatus status;
  final String search;

  @override
  bool operator ==(Object other) =>
      other is ResourceQuery &&
      other.languageId == languageId &&
      other.status == status &&
      other.search == search;

  @override
  int get hashCode => Object.hash(languageId, status, search);
}

/// The key of an entity translation: which text, in which language.
class TranslationKey {
  const TranslationKey(this.entity, this.entityId, this.languageId);
  final TranslatableEntity entity;
  final int entityId, languageId;

  @override
  bool operator ==(Object other) =>
      other is TranslationKey &&
      other.entity == entity &&
      other.entityId == entityId &&
      other.languageId == languageId;

  @override
  int get hashCode => Object.hash(entity, entityId, languageId);
}
