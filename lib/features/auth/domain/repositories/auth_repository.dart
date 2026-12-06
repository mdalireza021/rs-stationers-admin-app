import '../../../../core/result.dart';
import '../entities/auth_session.dart';

abstract class AuthRepository {
  Future<Result<AuthSession>> login(String email, String password);

  /// Ok when the account is an administrator (dashboard answers 200); a
  /// ForbiddenFailure when it is not.
  Future<Result<void>> verifyAdmin();

  Future<void> saveToken(String token);
  Future<void> clearToken();
}
