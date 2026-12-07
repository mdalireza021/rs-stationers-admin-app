import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/api_client.dart';
import 'package:rs_sta_admin_app/core/api/transfer.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';

/// Answers every request with [status], [body] and [headers]; keeps the request.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body, {this.headers = const {}});
  final int status;
  final List<int> body;
  final Map<String, List<String>> headers;
  RequestOptions? last;
  List<int> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        sent.addAll(chunk);
      }
    }
    return ResponseBody.fromBytes(body, status, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter a) => Dio(
  BaseOptions(baseUrl: 'https://api.test', contentType: 'application/json'),
)..httpClientAdapter = a;

void main() {
  group('filenameFromContentDisposition', () {
    test('plain, quoted and RFC 5987 forms', () {
      expect(
        filenameFromContentDisposition('attachment; filename="orders.csv"'),
        'orders.csv',
      );
      expect(
        filenameFromContentDisposition('attachment; filename=a.csv'),
        'a.csv',
      );
      expect(
        filenameFromContentDisposition(
          "attachment; filename=\"x.csv\"; filename*=UTF-8''pro%20ducts.csv",
        ),
        'pro ducts.csv',
      );
      expect(filenameFromContentDisposition('inline'), isNull);
      expect(filenameFromContentDisposition(null), isNull);
    });
  });

  test('uploadFile sends one multipart field with the chosen method', () async {
    final a = _Adapter(
      200,
      utf8.encode('{"data":{}}'),
      headers: {
        'content-type': ['application/json'],
      },
    );
    await _dio(a).uploadFile(
      '/admin/firebase-service-account',
      bytes: Uint8List.fromList(utf8.encode('{"type":"service_account"}')),
      filename: 'key.json',
      contentType: 'application/json',
      method: 'PUT',
    );
    expect(a.last!.method, 'PUT');
    expect(a.last!.contentType, startsWith('multipart/form-data'));
    final body = utf8.decode(a.sent);
    expect(body, contains('name="file"; filename="key.json"'));
    expect(body, contains('service_account'));
  });

  test('downloadBytes reads the name from the header', () async {
    final csv = utf8.encode('﻿id,name\n1,Pen\n');
    final a = _Adapter(
      200,
      csv,
      headers: {
        'content-type': ['text/csv; charset=utf-8'],
        'content-disposition': ['attachment; filename="products.csv"'],
      },
    );
    final f = await _dio(a).downloadBytes(
      '/admin/products/export',
      query: {'q': 'pen'},
      fallbackName: 'fallback.csv',
    );
    expect(f.filename, 'products.csv');
    expect(f.bytes, csv);
    expect(a.last!.queryParameters, {'q': 'pen'});
  });

  test('a download error is decoded so mapError reads it', () async {
    final a = _Adapter(
      413,
      utf8.encode(
        '{"message":"Export too large","errors":["Narrow the filters"]}',
      ),
      headers: {
        'content-type': ['application/json'],
      },
    );
    try {
      await _dio(a).downloadBytes('/x', fallbackName: 'x.csv');
      fail('should throw');
    } catch (e) {
      final f = mapError(e);
      expect(f, isA<PayloadTooLargeFailure>());
      expect(f.message, 'Export too large');
      expect(f.details, ['Narrow the filters']);
    }
  });

  group('FileRule', () {
    test('checks type and size', () {
      const r = FileRule.serviceAccountJson;
      expect(r.check('key.json', 1000), isNull);
      expect(r.check('key.txt', 10), 'Choose a JSON file.');
      expect(r.check('key.json', 40 * 1024), contains('limit is 32 KB'));
      expect(FileRule.picture.check('a.PNG', 10), isNull);
      expect(FileRule.picture.mimeFor('a.jpg'), 'image/jpeg');
    });

    test('formatBytes', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1536), '1.5 KB');
      expect(formatBytes(4 * 1024 * 1024), '4 MB');
    });
  });
}
