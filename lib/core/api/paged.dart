import '../config.dart';

/// A page of results, as the admin API returns it.
class Paged<T> {
  const Paged({
    required this.items,
    required this.pageNumber,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
  });

  final List<T> items;
  final int pageNumber;
  final int pageSize;
  final int totalCount;
  final int totalPages;

  bool get hasMore => pageNumber < totalPages;

  factory Paged.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) => Paged(
    items: (json['items'] as List? ?? const [])
        .map((e) => item(e as Map<String, dynamic>))
        .toList(),
    pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 1,
    pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
    totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
    totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
  );
}

/// Parameters of a list request.
class ListParams {
  const ListParams({
    this.page = 1,
    this.pageSize = AppConfig.defaultPageSize,
    this.query,
    this.extra = const {},
  });
  final int page;
  final int pageSize;
  final String? query;
  final Map<String, dynamic> extra;

  Map<String, dynamic> toQuery() => {
    'pageNumber': page,
    'pageSize': pageSize,
    if (query != null && query!.trim().isNotEmpty) 'q': query!.trim(),
    ...extra,
  };

  /// The search and filters alone, for endpoints that take no paging
  /// (CSV exports).
  Map<String, dynamic> toFilterQuery() =>
      toQuery()..removeWhere((k, _) => k == 'pageNumber' || k == 'pageSize');

  ListParams copyWith({int? page, int? pageSize, String? query}) => ListParams(
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    query: query ?? this.query,
    extra: extra,
  );
}
