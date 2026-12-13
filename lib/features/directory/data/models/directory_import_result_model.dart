import '../../domain/entities/directory_import_result.dart';

class DirectoryImportResultModel extends DirectoryImportResult {
  const DirectoryImportResultModel({
    required super.dryRun,
    required super.totalRows,
    required super.districtsAdded,
    required super.areasAdded,
    required super.rowsSkipped,
    required super.newDistricts,
  });

  factory DirectoryImportResultModel.fromJson(Map<String, dynamic> j) {
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return DirectoryImportResultModel(
      dryRun: j['dryRun'] as bool? ?? false,
      totalRows: n('totalRows'),
      districtsAdded: n('districtsAdded'),
      areasAdded: n('areasAdded'),
      rowsSkipped: n('rowsSkipped'),
      newDistricts: [
        for (final d in j['newDistricts'] as List? ?? const []) d.toString(),
      ],
    );
  }
}
