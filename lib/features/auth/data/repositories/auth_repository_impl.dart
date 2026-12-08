import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._local);
  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<Result<AuthSession>> login(String email, String password) =>
      guard(() async => AuthSession(await _remote.login(email, password)));

  @override
  Future<Result<void>> verifyAdmin() => guard(_remote.probeAdmin);

  @override
  Future<void> saveToken(String token) => _local.save(token);

  @override
  Future<void> clearToken() => _local.clear();
}
