import '../../../../core/storage/session_storage.dart';

class AuthLocalDataSource {
  AuthLocalDataSource(this._storage);
  final SessionStorage _storage;
  Future<void> save(String token) => _storage.writeToken(token);
  Future<void> clear() => _storage.clearToken();
}
