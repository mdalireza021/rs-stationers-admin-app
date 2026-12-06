import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/auth_local_data_source.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    AuthRemoteDataSource(ref.watch(dioProvider)),
    AuthLocalDataSource(ref.watch(sessionStorageProvider)),
  ),
);

final loginUseCaseProvider = Provider(
  (ref) => LoginUseCase(ref.watch(authRepositoryProvider)),
);
final verifyAdminUseCaseProvider = Provider(
  (ref) => VerifyAdminUseCase(ref.watch(authRepositoryProvider)),
);

enum AuthStatus { checking, unauthenticated, authenticated }

class AuthState {
  const AuthState(this.status, {this.message});
  final AuthStatus status;

  /// Why the user is signed out (not an administrator, session expired).
  final String? message;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    // A 401 anywhere clears the token: treat that as the session ending.
    ref.listen<String?>(tokenProvider, (prev, next) {
      if (next == null &&
          prev != null &&
          state.status == AuthStatus.authenticated) {
        ref.read(authRepositoryProvider).clearToken();
        state = const AuthState(
          AuthStatus.unauthenticated,
          message: 'Your session has expired. Sign in again.',
        );
      }
    });
    if (ref.read(tokenProvider) == null) {
      return const AuthState(AuthStatus.unauthenticated);
    }
    Future.microtask(_verifySavedSession);
    return const AuthState(AuthStatus.checking);
  }

  Future<void> _verifySavedSession() async {
    final r = await ref.read(verifyAdminUseCaseProvider)(const NoParams());
    switch (r) {
      case Ok():
        state = const AuthState(AuthStatus.authenticated);
      case Err(:final failure):
        // Offline at start-up: keep the token so a restart can retry.
        if (failure is! NetworkFailure) await _dropToken();
        state = AuthState(
          AuthStatus.unauthenticated,
          message: failure is UnauthorizedFailure ? null : failure.message,
        );
    }
  }

  /// Signs in and checks the account is an administrator. Returns an error message or null.
  Future<String?> login(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    final r = await ref.read(loginUseCaseProvider)(
      LoginParams(email, password),
    );
    if (r is Err<AuthSession>) return r.failure.message;
    final token = (r as Ok<AuthSession>).value.token;

    ref.read(tokenProvider.notifier).set(token);
    final admin = await ref.read(verifyAdminUseCaseProvider)(const NoParams());
    switch (admin) {
      case Ok():
        await repo.saveToken(token);
        state = const AuthState(AuthStatus.authenticated);
        return null;
      case Err(:final failure):
        await _dropToken();
        return failure is ForbiddenFailure
            ? 'This account is not an administrator.'
            : failure.message;
    }
  }

  Future<void> logout() async {
    state = const AuthState(AuthStatus.unauthenticated);
    await _dropToken();
  }

  Future<void> _dropToken() async {
    await ref.read(authRepositoryProvider).clearToken();
    ref.read(tokenProvider.notifier).set(null);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
