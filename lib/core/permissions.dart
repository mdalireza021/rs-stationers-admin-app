import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// The permission a 403 names, e.g. "...do not grant the `ManageOrders`
/// permission." (the system management ones are dotted: `system.jobs.read`) The API has no endpoint that lists an account's permissions,
/// so the app learns what is denied from these answers.
String? permissionFromForbiddenMessage(String? message) {
  if (message == null) return null;
  final m = RegExp(r'`([A-Za-z][A-Za-z.]*)`\s+permission').firstMatch(message);
  return m?.group(1);
}

/// Permissions the server has refused during this sign-in. Menu entries and
/// routes for them are hidden. Cleared whenever the token changes.
class DeniedPermissions extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.listen(tokenProvider, (_, _) => state = const {});
    return const {};
  }

  void deny(String permission) {
    if (!state.contains(permission)) state = {...state, permission};
  }
}

final deniedPermissionsProvider =
    NotifierProvider<DeniedPermissions, Set<String>>(DeniedPermissions.new);
