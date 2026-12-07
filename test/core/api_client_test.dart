import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/api_client.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';

DioException _error(
  int status,
  Object? body, {
  Map<String, List<String>>? headers,
}) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    response: Response(
      requestOptions: req,
      statusCode: status,
      data: body,
      headers: Headers.fromMap(headers ?? {}),
    ),
  );
}

void main() {
  test('non-network errors never expose raw exception text', () {
    final f = mapError(TypeError());
    expect(f, isA<ServerFailure>());
    expect(f.message, 'Unexpected response from the server.');
    expect(f.message, isNot(contains('type')));
  });

  test('unwrap returns data from the envelope', () {
    final res = Response(
      requestOptions: RequestOptions(path: '/x'),
      data: {
        'success': true,
        'data': {'a': 1},
      },
    );
    expect(unwrap(res), {'a': 1});
  });

  test('maps status codes to failures and keeps field errors', () {
    final f = mapError(
      _error(400, {
        'message': 'Bad',
        'errors': ['name should not be empty'],
      }),
    );
    expect(f, isA<ValidationFailure>());
    expect(f.details, ['name should not be empty']);
    expect(mapError(_error(401, {})), isA<UnauthorizedFailure>());
    expect(mapError(_error(403, {})), isA<ForbiddenFailure>());
    expect(mapError(_error(404, {})), isA<NotFoundFailure>());
    expect(mapError(_error(409, {})), isA<ConflictFailure>());
    expect(mapError(_error(500, {})), isA<ServerFailure>());
    expect(mapError(_error(413, {})), isA<PayloadTooLargeFailure>());
    expect(mapError(_error(502, {})), isA<ServiceUnavailableFailure>());
    expect(mapError(_error(503, {})), isA<ServiceUnavailableFailure>());
  });

  test('reads the mobile error envelope', () {
    final f = mapError(
      _error(401, {
        'Message': 'Wrong email or password',
        'ErrorList': ['Wrong email or password'],
      }),
    );
    expect(f.message, 'Wrong email or password');
    expect(f.details, isEmpty);
  });

  test('429 carries Retry-After', () {
    final f = mapError(
      _error(
        429,
        {'message': 'Too many'},
        headers: {
          'retry-after': ['30'],
        },
      ),
    );
    expect(f, isA<RateLimitFailure>());
    expect((f as RateLimitFailure).retryAfterSeconds, 30);
  });

  test('no response means a network failure', () {
    final e = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionError,
    );
    expect(mapError(e), isA<NetworkFailure>());
  });

  test('interceptor sends deviceId and a raw Token', () async {
    final dio = buildDio(
      deviceId: () => 'dev-1',
      token: () => 'abc',
      onUnauthorized: () {},
    );
    RequestOptions? seen;
    dio.httpClientAdapter = _Capture((o) => seen = o);
    await dio.get('/ping');
    expect(seen!.headers['deviceId'], 'dev-1');
    expect(seen!.headers['Token'], 'abc');
  });

  test('a 403 reports the permission it names', () async {
    final denied = <String>[];
    final dio = buildDio(
      deviceId: () => 'd',
      token: () => 't',
      onUnauthorized: () {},
      onForbidden: denied.add,
    );
    dio.httpClientAdapter = _Capture(
      (_) {},
      status: 403,
      body:
          '{"success":false,"message":"The customer\'s roles do not grant the `ManageOrders` permission."}',
    );
    await expectLater(dio.get('/admin/orders'), throwsA(isA<DioException>()));
    dio.httpClientAdapter = _Capture(
      (_) {},
      status: 403,
      body: '{"message":"No."}',
    );
    await expectLater(dio.get('/admin/orders'), throwsA(isA<DioException>()));
    expect(denied, ['ManageOrders']);
  });

  test('a 401 calls onUnauthorized except for login', () async {
    var calls = 0;
    final dio = buildDio(
      deviceId: () => 'd',
      token: () => null,
      onUnauthorized: () => calls++,
    );
    dio.httpClientAdapter = _Capture((_) {}, status: 401);
    await expectLater(dio.get('/admin/orders'), throwsA(isA<DioException>()));
    await expectLater(
      dio.post('/customer/login'),
      throwsA(isA<DioException>()),
    );
    expect(calls, 1);
  });
}

class _Capture implements HttpClientAdapter {
  _Capture(this.onRequest, {this.status = 200, this.body});
  final void Function(RequestOptions) onRequest;
  final int status;
  final String? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    onRequest(options);
    return ResponseBody.fromString(
      body ?? '{"success":true,"data":null}',
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
