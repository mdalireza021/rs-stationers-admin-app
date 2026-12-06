import '../../../../core/result.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  const LoginParams(this.email, this.password);
  final String email;
  final String password;
}

class LoginUseCase implements UseCase<AuthSession, LoginParams> {
  LoginUseCase(this._repo);
  final AuthRepository _repo;
  @override
  Future<Result<AuthSession>> call(LoginParams p) =>
      _repo.login(p.email.trim(), p.password);
}

class VerifyAdminUseCase implements UseCase<void, NoParams> {
  VerifyAdminUseCase(this._repo);
  final AuthRepository _repo;
  @override
  Future<Result<void>> call(NoParams _) => _repo.verifyAdmin();
}
