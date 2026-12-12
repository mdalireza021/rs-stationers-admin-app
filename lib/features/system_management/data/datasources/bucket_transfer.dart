import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/system_restore.dart';

/// Reports bytes moved so far out of the total (-1 when unknown).
typedef BucketProgress = void Function(int done, int total);

/// Receives the one digest a chunked hash produces.
class _DigestSink implements Sink<Digest> {
  late Digest digest;
  @override
  void add(Digest data) => digest = data;
  @override
  void close() {}
}

/// What reading a file once told us.
class FileDigest {
  const FileDigest(this.sha256, this.length);

  /// Lower case hex.
  final String sha256;
  final int length;
}

/// Downloads and uploads backup files straight to the storage bucket.
///
/// It uses its **own** Dio: the signed URL covers the request, so the app's
/// `Token` and `deviceId` headers must not be added. Bodies are streamed and
/// never held in memory, and a signed URL is never logged or put in an error.
class BucketTransfer {
  BucketTransfer({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              // A dump can take a while on a slow link; only the gaps count.
              receiveTimeout: const Duration(minutes: 2),
              sendTimeout: const Duration(minutes: 2),
              validateStatus: (s) => s != null && s >= 200 && s < 300,
            ),
          );

  final Dio _dio;

  /// Streams the file to [destination], checks its SHA-256 against
  /// [expectedSha256] and deletes it again when they differ or anything fails.
  Future<void> download(
    SignedRequest request,
    File destination, {
    required String expectedSha256,
    BucketProgress? onProgress,
    CancelToken? cancelToken,
  }) async {
    IOSink? sink;
    try {
      final response = await _dio.requestUri<ResponseBody>(
        Uri.parse(request.url),
        options: Options(
          method: request.method,
          headers: request.headers,
          responseType: ResponseType.stream,
        ),
        cancelToken: cancelToken,
      );
      final body = response.data!;
      final total = int.tryParse(
        response.headers.value('content-length') ?? '',
      );
      final digestOut = _DigestSink();
      final digestIn = sha256.startChunkedConversion(digestOut);
      await destination.parent.create(recursive: true);
      sink = destination.openWrite();
      var done = 0;
      await for (final chunk in body.stream) {
        digestIn.add(chunk);
        sink.add(chunk);
        done += chunk.length;
        onProgress?.call(done, total ?? -1);
      }
      digestIn.close();
      await sink.close();
      sink = null;
      if (digestOut.digest.toString() != expectedSha256.toLowerCase()) {
        throw const FileRejectedFailure(
          'The downloaded file does not match its checksum, so it was '
          'deleted. Try again.',
        );
      }
    } on DioException catch (e) {
      await _discard(sink, destination);
      throw _failure(e, 'download');
    } catch (_) {
      await _discard(sink, destination);
      rethrow;
    }
  }

  /// PUTs [bytes] with exactly the signed headers. A 2xx answer means stored;
  /// the bucket refuses a body that differs from the declared SHA-256.
  Future<void> upload(
    SignedRequest request, {
    required Stream<List<int>> bytes,
    required int length,
    BucketProgress? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      await _dio.requestUri<void>(
        Uri.parse(request.url),
        data: bytes,
        options: Options(
          method: request.method,
          headers: {...request.headers, Headers.contentLengthHeader: length},
        ),
        onSendProgress: onProgress,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _failure(e, 'upload');
    }
  }

  /// Reads [bytes] once for its SHA-256 and length, never keeping it.
  static Future<FileDigest> digest(Stream<List<int>> bytes) async {
    final out = _DigestSink();
    final input = sha256.startChunkedConversion(out);
    var length = 0;
    await for (final chunk in bytes) {
      input.add(chunk);
      length += chunk.length;
    }
    input.close();
    return FileDigest(out.digest.toString(), length);
  }

  Future<void> _discard(IOSink? sink, File file) async {
    try {
      await sink?.close();
    } catch (_) {}
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Failure _failure(DioException e, String what) {
    if (e.type == DioExceptionType.cancel) {
      return const ServerFailure('Cancelled');
    }
    final status = e.response?.statusCode;
    if (status == null) return const NetworkFailure();
    return switch (status) {
      // The bucket's BadDigest: the file differs from the declared checksum.
      400 => const FileRejectedFailure(
        'The storage service refused the file because it did not match its '
        'checksum. Pick it again.',
      ),
      403 || 401 => const ConflictFailure(
        'The link has expired. Start again to get a new one.',
      ),
      _ => ServiceUnavailableFailure(
        'The storage service could not complete the $what ($status).',
      ),
    };
  }
}
