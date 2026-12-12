import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../error/failures.dart';
import '../permissions.dart' show permissionFromForbiddenMessage;
import 'endpoints.dart';

/// Builds the Dio instance every remote data source shares.
///
/// Adds the `deviceId` header to every request and the raw `Token` header
/// (no `Bearer` prefix) when signed in.
Dio buildDio({
  required String Function() deviceId,
  required String? Function() token,
  required void Function() onUnauthorized,
  void Function(String permission)? onForbidden,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
      validateStatus: (s) => s != null && s >= 200 && s < 300,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers['deviceId'] = deviceId();
        final t = token();
        if (t != null) {
          options.headers['Token'] = t;
        }
        handler.next(options);
      },
      onError: (e, handler) {
        final isLogin = e.requestOptions.path.contains(Endpoints.login);
        if (e.response?.statusCode == 401 && !isLogin) {
          onUnauthorized();
        }
        if (e.response?.statusCode == 403 && onForbidden != null) {
          final body = e.response?.data;
          final message = body is Map
              ? (body['message'] ?? body['Message'])?.toString()
              : null;
          final permission = permissionFromForbiddenMessage(message);
          if (permission != null) onForbidden(permission);
        }
        handler.next(e);
      },
    ),
  );
  return dio;
}

/// Unwraps `{success, message, data}` and returns `data`.
dynamic unwrap(Response<dynamic> response) {
  final body = response.data;
  if (body is Map<String, dynamic> && body.containsKey('data')) {
    return body['data'];
  }
  return body;
}

/// Maps a transport error to a [Failure], reading the admin or mobile error envelope.
Failure mapError(Object error) {
  if (error is Failure) return error;
  if (error is! DioException) {
    // Parsing/programming errors must not reach users as raw exception text.
    return ServerFailure('Unexpected response from the server.', [
      if (kDebugMode) error.toString(),
    ]);
  }
  final res = error.response;
  if (res == null) {
    return error.type == DioExceptionType.cancel
        ? const ServerFailure('Cancelled')
        : const NetworkFailure();
  }
  final body = res.data;
  var message = 'Request failed (${res.statusCode}).';
  var details = <String>[];
  String? code;
  if (body is Map) {
    final c = body['code'];
    if (c is String && c.isNotEmpty) code = c;
    message = (body['message'] ?? body['Message'] ?? message).toString();
    final list = body['errors'] ?? body['ErrorList'];
    if (list is List) {
      details = list
          .map((e) => e.toString())
          .where((e) => e != message)
          .toList();
    }
  }
  switch (res.statusCode) {
    case 400 || 422:
      return ValidationFailure(message, details, code);
    case 401:
      return UnauthorizedFailure(message, details, code);
    case 403:
      return ForbiddenFailure(message, details, code);
    case 404:
      return NotFoundFailure(message, details, code);
    case 409:
      return ConflictFailure(message, details, code);
    case 413:
      return PayloadTooLargeFailure(message, details, code);
    case 502 || 503:
      return ServiceUnavailableFailure(message, details, code);
    case 429:
      final retry = int.tryParse(res.headers.value('retry-after') ?? '');
      return RateLimitFailure(
        retry == null ? message : '$message Try again in $retry seconds.',
        retryAfterSeconds: retry,
        code: code,
      );
    default:
      return ServerFailure(message, details, code);
  }
}
