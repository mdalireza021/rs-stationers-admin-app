class ProductSummary {
  const ProductSummary({
    required this.productId,
    required this.name,
    required this.seName,
    required this.sku,
    required this.price,
    required this.published,
    required this.stockQuantity,
    required this.hasCombinations,
    required this.updatedAt,
  });

  final int productId;
  final String name;
  final String seName;
  final String? sku;
  final double price;
  final bool published;
  final int stockQuantity;
  final bool hasCombinations;
  final DateTime? updatedAt;
}
