import '../../../../core/api/paged.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/export_target.dart';

abstract interface class ExportsRepository {
  /// The rows of [target] that pass [params]' search and filters, as CSV.
  Future<Result<ExportedFile>> exportCsv(
    ExportTarget target,
    ListParams params, {
    ProgressListener? onProgress,
  });
}
