import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../files/domain/transfer_control.dart';

/// Reports bytes moved so far out of [total] (total is -1 when unknown).
typedef TransferProgress = void Function(int done, int total);

/// A file the server sent back.
class DownloadedFile {
  const DownloadedFile({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });
  final Uint8List bytes;
  final String filename;
  final String contentType;
}

/// Uploads and downloads on the shared [Dio], keeping the auth headers and
/// error mapping. Request bodies are never logged.
extension DioTransfer on Dio {
  /// Sends one file as the multipart field [field] and returns the response.
  Future<Response<dynamic>> uploadFile(
    String path, {
    required Uint8List bytes,
    required String filename,
    required String contentType,
    String field = 'file',
    String method = 'POST',
    Map<String, dynamic>? query,
    TransferProgress? onSendProgress,
    CancelToken? cancelToken,
  }) {
    final form = FormData.fromMap({
      field: MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(contentType),
      ),
    });
    return request<dynamic>(
      path,
      data: form,
      queryParameters: query,
      options: Options(method: method),
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }

  /// GETs [path] as raw bytes. The file name comes from `Content-Disposition`,
  /// else [fallbackName].
  Future<DownloadedFile> downloadBytes(
    String path, {
    Map<String, dynamic>? query,
    required String fallbackName,
    TransferProgress? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await get<List<int>>(
        path,
        queryParameters: query,
        options: Options(responseType: ResponseType.bytes),
        onReceiveProgress: onReceiveProgress,
        cancelToken: cancelToken,
      );
      return DownloadedFile(
        bytes: Uint8List.fromList(res.data ?? const []),
        filename:
            filenameFromContentDisposition(
              res.headers.value('content-disposition'),
            ) ??
            fallbackName,
        contentType:
            res.headers.value(Headers.contentTypeHeader) ??
            'application/octet-stream',
      );
    } on DioException catch (e) {
      // Errors arrive as bytes too; decode the JSON envelope for mapError.
      final data = e.response?.data;
      if (data is List<int>) {
        try {
          e.response!.data = jsonDecode(utf8.decode(data));
        } catch (_) {
          e.response!.data = null;
        }
      }
      rethrow;
    }
  }
}

/// `attachment; filename="orders.csv"` -> `orders.csv`. Prefers the RFC 5987
/// `filename*` form when present.
String? filenameFromContentDisposition(String? header) {
  if (header == null) return null;
  final star = RegExp(
    r"filename\*\s*=\s*([^']*)'[^']*'([^;]+)",
    caseSensitive: false,
  ).firstMatch(header);
  if (star != null) {
    try {
      return Uri.decodeComponent(star.group(2)!.trim());
    } catch (_) {}
  }
  final plain = RegExp(
    r'filename\s*=\s*"?([^";]+)"?',
    caseSensitive: false,
  ).firstMatch(header);
  final name = plain?.group(1)?.trim();
  return name == null || name.isEmpty ? null : name;
}

/// Bridges the domain [Cancellation] and progress callback to Dio.
({CancelToken token, TransferProgress? progress}) dioTransferControls(
  Cancellation? cancellation,
  ProgressListener? onProgress,
) {
  final token = CancelToken();
  cancellation?.whenCancelled.then((_) => token.cancel('Cancelled'));
  return (
    token: token,
    progress: onProgress == null
        ? null
        : (done, total) => onProgress(total > 0 ? done / total : null),
  );
}
