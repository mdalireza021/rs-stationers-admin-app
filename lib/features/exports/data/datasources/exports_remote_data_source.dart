import 'package:dio/dio.dart';

import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/api/transfer.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/format.dart';
import '../../domain/entities/export_target.dart';

class ExportsRemoteDataSource {
  ExportsRemoteDataSource(this._dio, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final Dio _dio;
  final DateTime Function() _now;

  static String pathFor(ExportTarget t) => switch (t) {
    ExportTarget.orders => Endpoints.ordersExport,
    ExportTarget.products => Endpoints.productsExport,
    ExportTarget.customers => Endpoints.customersExport,
  };

  Future<ExportedFile> exportCsv(
    ExportTarget target,
    ListParams params, {
    ProgressListener? onProgress,
  }) async {
    final c = dioTransferControls(null, onProgress);
    final f = await _dio.downloadBytes(
      pathFor(target),
      query: params.toFilterQuery(),
      fallbackName: '${target.fileStem}-${apiDate(_now())}.csv',
      onReceiveProgress: c.progress,
      cancelToken: c.token,
    );
    return ExportedFile(bytes: f.bytes, name: f.filename, mimeType: 'text/csv');
  }
}
