import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Keeps the sign-in token and the per-install device id on the device.
class SessionStorage {
  SessionStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;

  static const _tokenKey = 'token';
  static const _deviceKey = 'deviceId';

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  /// Made up once per install, then reused.
  Future<String> deviceId() async {
    final existing = await _storage.read(key: _deviceKey);
    if (existing != null && isValidDeviceId(existing)) return existing;
    final id = 'rsadmin-${const Uuid().v4()}';
    await _storage.write(key: _deviceKey, value: id);
    return id;
  }
}

final _deviceIdPattern = RegExp(r'^[A-Za-z0-9._:-]{1,128}$');

/// 1-128 characters: letters, digits, `.`, `_`, `:`, `-`.
bool isValidDeviceId(String id) => _deviceIdPattern.hasMatch(id);
