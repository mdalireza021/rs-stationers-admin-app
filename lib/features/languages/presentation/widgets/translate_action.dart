import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/widgets.dart';
import '../../domain/entities/language.dart';
import '../providers/languages_providers.dart';

/// Opens the translation of one item. Asks which language when the store has
/// several besides the default; goes straight there when it has one.
Future<void> openTranslation(
  BuildContext context,
  WidgetRef ref,
  TranslatableEntity entity,
  int entityId,
) async {
  final List<Language> all;
  try {
    all = await ref.read(languagesProvider.future);
  } catch (e) {
    if (context.mounted) AppToast.error(context, 'Could not load languages');
    return;
  }
  if (!context.mounted) return;
  final others = [
    for (final l in all)
      if (!l.isDefault) l,
  ];
  if (others.isEmpty) {
    AppToast.info(context, 'Add a language first, under Languages');
    return;
  }
  Language? chosen = others.length == 1 ? others.first : null;
  chosen ??= await showModalBottomSheet<Language>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final l in others)
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text('${l.name} · ${l.nativeName}'),
              subtitle: l.isActive ? null : const Text('Not active yet'),
              onTap: () => Navigator.pop(c, l),
            ),
        ],
      ),
    ),
  );
  if (chosen == null || !context.mounted) return;
  context.push(
    '/languages/${chosen.languageId}/translate/${entity.wire}/$entityId',
  );
}
