import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';
import 'permissions.dart';
import 'storage/session_storage.dart';

/// Overridden in `main()` once the device id is read.
final deviceIdProvider = Provider<String>(
  (ref) => throw UnimplementedError('deviceIdProvider not overridden'),
);

/// Overridden in `main()` with the token saved by the last sign-in, if any.
final initialTokenProvider = Provider<String?>((ref) => null);

final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => SessionStorage(),
);

/// The sign-in token in memory. Setting it to null signs the user out.
class TokenNotifier extends Notifier<String?> {
  @override
  String? build() => ref.read(initialTokenProvider);
  void set(String? token) => state = token;
}

final tokenProvider = NotifierProvider<TokenNotifier, String?>(
  TokenNotifier.new,
);

final dioProvider = Provider<Dio>(
  (ref) => buildDio(
    deviceId: () => ref.read(deviceIdProvider),
    token: () => ref.read(tokenProvider),
    // A 401 anywhere drops the token; the auth controller reacts to that.
    onUnauthorized: () => ref.read(tokenProvider.notifier).set(null),
    // A 403 names the permission the account lacks; hide that area.
    onForbidden: (p) => ref.read(deniedPermissionsProvider.notifier).deny(p),
  ),
);
