/// What a directory CSV import added, or would add on a dry run.
class DirectoryImportResult {
  const DirectoryImportResult({
    required this.dryRun,
    required this.totalRows,
    required this.districtsAdded,
    required this.areasAdded,
    required this.rowsSkipped,
    required this.newDistricts,
  });

  /// True when nothing was saved and the counts are a preview.
  final bool dryRun;
  final int totalRows;
  final int districtsAdded;

  /// Areas are cities in this app.
  final int areasAdded;

  /// Rows that add nothing (the place exists already).
  final int rowsSkipped;

  /// Names of the districts added (or to be added).
  final List<String> newDistricts;

  bool get addsNothing => districtsAdded == 0 && areasAdded == 0;
}
