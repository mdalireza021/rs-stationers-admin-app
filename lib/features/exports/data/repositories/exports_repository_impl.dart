import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../../domain/entities/export_target.dart';
import '../../domain/repositories/exports_repository.dart';
import '../datasources/exports_remote_data_source.dart';

class ExportsRepositoryImpl implements ExportsRepository {
  ExportsRepositoryImpl(this._remote);
  final ExportsRemoteDataSource _remote;

  @override
  Future<Result<ExportedFile>> exportCsv(
    ExportTarget target,
    ListParams params, {
    ProgressListener? onProgress,
  }) => guard(() => _remote.exportCsv(target, params, onProgress: onProgress));
}
