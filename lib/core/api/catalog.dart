import 'dart:math';

import 'package:dio/dio.dart';

import 'api_client.dart';
import 'paged.dart';

/// Helpers for the `/admin/catalog` routes. Their lists answer with
/// `{items, totalCount}` only and search with `search`, unlike the older ones.
Map<String, dynamic> catalogQuery(ListParams p) => {
  'pageNumber': p.page,
  'pageSize': p.pageSize,
  if (p.query != null && p.query!.trim().isNotEmpty) 'search': p.query!.trim(),
  ...p.extra,
};

Paged<T> catalogPage<T>(
  dynamic data,
  ListParams p,
  T Function(Map<String, dynamic>) item,
) {
  final json = data as Map<String, dynamic>;
  final total = (json['totalCount'] as num?)?.toInt() ?? 0;
  return Paged(
    items: jsonList(json['items'], item),
    pageNumber: p.page,
    pageSize: p.pageSize,
    totalCount: total,
    totalPages: max(1, (total / p.pageSize).ceil()),
  );
}

List<T> jsonList<T>(dynamic v, T Function(Map<String, dynamic>) item) => [
  for (final e in v as List? ?? const []) item(e as Map<String, dynamic>),
];

Map<String, dynamic> jsonMap(Response<dynamic> r) =>
    unwrap(r) as Map<String, dynamic>;

int? jsonInt(dynamic v) => (v as num?)?.toInt();

/// Every page of a list, for pickers and dropdowns.
Future<List<T>> fetchAllPages<T>(
  Dio dio,
  String path,
  T Function(Map<String, dynamic>) item, {
  Map<String, dynamic> query = const {},
}) async {
  final all = <T>[];
  for (var page = 1; ; page++) {
    final data = jsonMap(
      await dio.get(
        path,
        queryParameters: {'pageNumber': page, 'pageSize': 100, ...query},
      ),
    );
    final items = jsonList(data['items'], item);
    all.addAll(items);
    if (items.isEmpty || all.length >= (jsonInt(data['totalCount']) ?? 0)) {
      return all;
    }
  }
}
