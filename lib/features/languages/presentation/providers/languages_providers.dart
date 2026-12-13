import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/providers.dart';
import '../../data/datasources/languages_remote_data_source.dart';
import '../../data/repositories/languages_repository_impl.dart';
import '../../domain/entities/language.dart';
import '../../domain/repositories/languages_repository.dart';

/// Rows asked for at once in the label and missing-text lists.
const languagePageSize = 50;

final languagesRepositoryProvider = Provider<LanguagesRepository>(
  (ref) => LanguagesRepositoryImpl(
    LanguagesRemoteDataSource(ref.watch(dioProvider)),
  ),
);

/// Every language (at most 30), so the screen filters on the device.
final languagesProvider = FutureProvider.autoDispose<List<Language>>(
  (ref) async =>
      (await ref.watch(languagesRepositoryProvider).list()).getOrThrow(),
);

final languageProvider = FutureProvider.autoDispose.family<Language, int>(
  (ref, id) async =>
      (await ref.watch(languagesRepositoryProvider).get(id)).getOrThrow(),
);

/// One page of a language's labels. Pages are appended by the screen.
final languageResourcesProvider = FutureProvider.autoDispose
    .family<Paged<LanguageResource>, (ResourceQuery, int)>(
      (ref, args) async =>
          (await ref
                  .watch(languagesRepositoryProvider)
                  .resources(
                    args.$1.languageId,
                    status: args.$1.status,
                    search: args.$1.search,
                    page: args.$2,
                    pageSize: languagePageSize,
                  ))
              .getOrThrow(),
    );

final entityTranslationProvider = FutureProvider.autoDispose
    .family<EntityTranslation, TranslationKey>(
      (ref, key) async =>
          (await ref.watch(languagesRepositoryProvider).translation(key))
              .getOrThrow(),
    );

final missingTranslationsProvider = FutureProvider.autoDispose
    .family<Paged<MissingTranslation>, (MissingQuery, int)>(
      (ref, args) async =>
          (await ref
                  .watch(languagesRepositoryProvider)
                  .missing(args.$1, page: args.$2, pageSize: languagePageSize))
              .getOrThrow(),
    );

/// After any change to a language or its text: the list, the progress counts
/// and, with [id], the language's own data.
void invalidateLanguages(WidgetRef ref, [int? id]) {
  ref.invalidate(languagesProvider);
  if (id != null) ref.invalidate(languageProvider(id));
}
