import '../../../../core/api/paged.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/export_target.dart';
import '../repositories/exports_repository.dart';

class ExportCsvParams {
  const ExportCsvParams(this.target, this.params, {this.onProgress});
  final ExportTarget target;

  /// The list's current search and filters; paging is ignored.
  final ListParams params;
  final ProgressListener? onProgress;
}

class ExportCsvUseCase implements UseCase<ExportedFile, ExportCsvParams> {
  ExportCsvUseCase(this._repo);
  final ExportsRepository _repo;

  @override
  Future<Result<ExportedFile>> call(ExportCsvParams p) =>
      _repo.exportCsv(p.target, p.params, onProgress: p.onProgress);
}
