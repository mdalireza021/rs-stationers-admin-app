import '../../../../core/format.dart';
import '../../domain/entities/product_summary.dart';

class ProductSummaryModel extends ProductSummary {
  const ProductSummaryModel({
    required super.productId,
    required super.name,
    required super.seName,
    required super.sku,
    required super.price,
    required super.published,
    required super.stockQuantity,
    required super.hasCombinations,
    required super.updatedAt,
    super.categoryIds,
    super.manufacturerIds,
  });

  factory ProductSummaryModel.fromJson(Map<String, dynamic> j) =>
      ProductSummaryModel(
        productId: (j['productId'] as num).toInt(),
        name: j['name'] as String,
        seName: j['seName'] as String,
        sku: j['sku'] as String?,
        price: (j['price'] as num).toDouble(),
        published: j['published'] as bool? ?? false,
        stockQuantity: (j['stockQuantity'] as num).toInt(),
        hasCombinations: j['hasCombinations'] as bool? ?? false,
        updatedAt: parseDate(j['updatedAt']),
        categoryIds: [
          for (final e in j['categoryIds'] as List? ?? const [])
            (e as num).toInt(),
        ],
        manufacturerIds: [
          for (final e in j['manufacturerIds'] as List? ?? const [])
            (e as num).toInt(),
        ],
      );
}
