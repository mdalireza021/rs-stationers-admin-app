/// The lists the admin API can export as CSV.
enum ExportTarget {
  orders('orders'),
  products('products'),
  customers('customers');

  const ExportTarget(this.fileStem);

  /// Start of the default file name, for example `orders-2026-12-07.csv`.
  final String fileStem;

  /// The API caps one export at this many rows.
  static const maxRows = 10000;
}
