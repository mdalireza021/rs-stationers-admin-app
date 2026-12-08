import 'package:dio/dio.dart';

import '../../../../core/api/endpoints.dart';
import '../../../../core/error/failures.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);
  final Dio _dio;

  /// `POST /customer/login`; the mobile envelope is `{Data, Message, ErrorList}`.
  Future<String> login(String email, String password) async {
    final res = await _dio.post(
      Endpoints.login,
      data: {
        'Data': {
          'Phone': null,
          'Otp': null,
          'ChoosenEmail': null,
          'Email': email,
          'PhoneEnabled': false,
          'Password': password,
          'RememberMe': false,
        },
      },
    );
    final token = (res.data as Map)['Data']?['Token'];
    if (token is! String || token.isEmpty) {
      throw const ServerFailure('The server did not return a token.');
    }
    return token;
  }

  /// 200 means the account is an administrator, 403 means it is not.
  Future<void> probeAdmin() => _dio.get(Endpoints.dashboard);
}
