import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Set by a form shown inside the shell while it has unsaved edits, so the
/// menus can ask before switching section (a back-gesture guard cannot see
/// that). The form must watch it: it resets once the form is gone.
final unsavedChangesProvider = StateProvider.autoDispose<bool>((ref) => false);
