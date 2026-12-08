import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/orders/data/repositories/orders_repository_impl.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.bytes, this.headers);
  final int status;
  final List<int> bytes;
  final Map<String, List<String>> headers;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromBytes(bytes, status, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

OrdersRepositoryImpl _repo(_Adapter a) => OrdersRepositoryImpl(
  OrdersRemoteDataSource(
    Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
  ),
);

void main() {
  test('downloads the PDF with the server file name', () async {
    final a = _Adapter(
      200,
      [37, 80, 68, 70],
      {
        Headers.contentTypeHeader: ['application/pdf'],
        'content-disposition': ['attachment; filename="invoice-RS-000007.pdf"'],
      },
    );
    final r = await _repo(a).downloadInvoice(7, 'RS-000007');
    expect(a.last!.path, '/admin/orders/7/invoice');
    final f = (r as Ok).value;
    expect(f.name, 'invoice-RS-000007.pdf');
    expect(f.mimeType, 'application/pdf');
    expect(f.bytes, [37, 80, 68, 70]);
  });

  test('falls back to the order number for the name', () async {
    final a = _Adapter(
      200,
      [1],
      {
        Headers.contentTypeHeader: ['application/pdf'],
      },
    );
    final r = await _repo(a).downloadInvoice(7, 'RS-000007');
    expect((r as Ok).value.name, 'invoice-RS-000007.pdf');
  });

  test('a 404 JSON error sent as bytes becomes NotFoundFailure', () async {
    final a = _Adapter(
      404,
      utf8.encode(
        jsonEncode({
          'success': false,
          'message': 'Order not found',
          'statusCode': 404,
          'errors': ['There is no order with id 999'],
        }),
      ),
      {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
    final r = await _repo(a).downloadInvoice(999, 'RS-000999');
    final failure = (r as Err).failure;
    expect(failure, isA<NotFoundFailure>());
    expect(failure.message, 'Order not found');
  });
}
