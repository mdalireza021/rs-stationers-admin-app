import '../../../../core/format.dart';

/// How a coupon takes money off. The values are the API's.
enum DiscountType {
  percentage('PERCENTAGE', 'Percentage'),
  fixedAmount('FIXED_AMOUNT', 'Fixed amount'),
  freeShipping('FREE_SHIPPING', 'Free delivery');

  const DiscountType(this.api, this.label);
  final String api, label;

  static DiscountType from(String? v) => values.firstWhere(
    (t) => t.api == v,
    orElse: () => DiscountType.percentage,
  );
}

enum CouponScope {
  allProducts('ALL_PRODUCTS', 'All products'),
  products('SPECIFIC_PRODUCTS', 'Chosen products'),
  categories('SPECIFIC_CATEGORIES', 'Chosen categories');

  const CouponScope(this.api, this.label);
  final String api, label;

  static CouponScope from(String? v) =>
      values.firstWhere((s) => s.api == v, orElse: () => allProducts);
}

/// A coupon's status, as the API words it.
abstract final class CouponStatus {
  static const draft = 'DRAFT';
  static const active = 'ACTIVE';
  static const inactive = 'INACTIVE';
  static const archived = 'ARCHIVED';

  static const labels = {
    draft: 'Draft',
    active: 'Active',
    inactive: 'Inactive',
    archived: 'Archived',
  };
}

/// Something a coupon is limited to: a product, a category or a customer.
class CouponTarget {
  const CouponTarget(this.id, this.name, {this.email});
  final int id;
  final String name;
  final String? email;

  String get label => name.isEmpty ? 'Customer $id' : name;
}

/// A coupon as the API describes it. The list leaves out the description and
/// the three lists. Money is the decimal text the API sends: the app shows it
/// and never works a discount out.
class Coupon {
  const Coupon({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.discountType,
    required this.discountValue,
    this.minimumOrderAmount = '0',
    this.maximumDiscountAmount,
    this.startsAt,
    this.expiresAt,
    this.totalUsageLimit,
    this.perCustomerUsageLimit,
    this.firstOrderOnly = false,
    this.applicabilityScope = CouponScope.allProducts,
    required this.status,
    this.isPublic = false,
    this.usageCount = 0,
    this.products = const [],
    this.categories = const [],
    this.customers = const [],
    this.createdAt,
    this.updatedAt,
    this.archivedAt,
  });

  final String id, code, name;
  final String? description;
  final DiscountType discountType;
  final String discountValue, minimumOrderAmount;
  final String? maximumDiscountAmount;
  final DateTime? startsAt, expiresAt, createdAt, updatedAt, archivedAt;
  final int? totalUsageLimit, perCustomerUsageLimit;
  final bool firstOrderOnly, isPublic;
  final CouponScope applicabilityScope;
  final String status;
  final int usageCount;
  final List<CouponTarget> products, categories, customers;

  bool get archived => status == CouponStatus.archived;
  bool get expired => expiresAt != null && !expiresAt!.isAfter(DateTime.now());
  bool get specificCustomers => customers.isNotEmpty;

  /// "10%", "৳50 off" or "Free delivery".
  String get discountLabel => switch (discountType) {
    DiscountType.percentage => '${_trim(discountValue)}%',
    DiscountType.fixedAmount =>
      '${formatTaka(num.tryParse(discountValue))} off',
    DiscountType.freeShipping => 'Free delivery',
  };

  /// "3 / 100", or "3 / unlimited".
  String get usageLabel => '$usageCount / ${totalUsageLimit ?? 'unlimited'}';
}

String _trim(String v) =>
    v.contains('.') ? v.replaceFirst(RegExp(r'\.?0+$'), '') : v;

/// What the form sends. Strings stay strings.
class CouponDraft {
  const CouponDraft({
    required this.code,
    required this.name,
    this.description,
    required this.discountType,
    this.discountValue,
    this.minimumOrderAmount,
    this.maximumDiscountAmount,
    this.startsAt,
    this.expiresAt,
    this.totalUsageLimit,
    this.perCustomerUsageLimit,
    this.firstOrderOnly = false,
    this.applicabilityScope = CouponScope.allProducts,
    this.productIds = const [],
    this.categoryIds = const [],
    this.specificCustomers = false,
    this.customerIds = const [],
    this.isPublic = false,
    this.status = CouponStatus.draft,
  });

  final String code, name;
  final String? description;
  final DiscountType discountType;
  final String? discountValue, minimumOrderAmount, maximumDiscountAmount;
  final DateTime? startsAt, expiresAt;
  final int? totalUsageLimit, perCustomerUsageLimit;
  final bool firstOrderOnly, specificCustomers, isPublic;
  final CouponScope applicabilityScope;
  final List<int> productIds, categoryIds, customerIds;
  final String status;

  /// Every field, for a new coupon.
  Map<String, dynamic> toCreateJson() => {
    'code': code,
    'name': name,
    'description': ?description,
    'discountType': discountType.api,
    if (discountType != DiscountType.freeShipping)
      'discountValue': ?discountValue,
    'minimumOrderAmount': ?minimumOrderAmount,
    'maximumDiscountAmount': ?maximumDiscountAmount,
    'startsAt': ?startsAt?.toUtc().toIso8601String(),
    'expiresAt': ?expiresAt?.toUtc().toIso8601String(),
    'totalUsageLimit': ?totalUsageLimit,
    'perCustomerUsageLimit': ?perCustomerUsageLimit,
    'firstOrderOnly': firstOrderOnly,
    'applicabilityScope': applicabilityScope.api,
    'productIds': applicabilityScope == CouponScope.products
        ? productIds
        : <int>[],
    'categoryIds': applicabilityScope == CouponScope.categories
        ? categoryIds
        : <int>[],
    'customerEligibility': specificCustomers
        ? 'SPECIFIC_CUSTOMERS'
        : 'ALL_CUSTOMERS',
    'customerIds': specificCustomers ? customerIds : <int>[],
    'isPublic': isPublic,
    'status': status,
  };

  /// Only what differs from [old], for `PATCH`: a used coupon keeps its code
  /// and type, which are then not sent. An emptied limit or date is sent as
  /// `null`.
  Map<String, dynamic> changesFrom(Coupon old) {
    final body = <String, dynamic>{};
    if (code != old.code) body['code'] = code;
    if (name != old.name) body['name'] = name;
    if ((description ?? '') != (old.description ?? '')) {
      body['description'] = description;
    }
    if (discountType != old.discountType) {
      body['discountType'] = discountType.api;
    }
    if (discountType != DiscountType.freeShipping &&
        discountValue != null &&
        !_sameMoney(discountValue!, old.discountValue)) {
      body['discountValue'] = discountValue;
    }
    if (!_sameMoney(minimumOrderAmount ?? '0', old.minimumOrderAmount)) {
      body['minimumOrderAmount'] = minimumOrderAmount ?? '0';
    }
    final cap = discountType == DiscountType.percentage
        ? maximumDiscountAmount
        : null;
    if (!_sameMoney(cap ?? '', old.maximumDiscountAmount ?? '')) {
      body['maximumDiscountAmount'] = cap;
    }
    if (startsAt != old.startsAt) {
      body['startsAt'] = startsAt?.toUtc().toIso8601String();
    }
    if (expiresAt != old.expiresAt) {
      body['expiresAt'] = expiresAt?.toUtc().toIso8601String();
    }
    if (totalUsageLimit != old.totalUsageLimit) {
      body['totalUsageLimit'] = totalUsageLimit;
    }
    if (perCustomerUsageLimit != old.perCustomerUsageLimit) {
      body['perCustomerUsageLimit'] = perCustomerUsageLimit;
    }
    if (firstOrderOnly != old.firstOrderOnly) {
      body['firstOrderOnly'] = firstOrderOnly;
    }
    if (isPublic != old.isPublic) body['isPublic'] = isPublic;

    final scopeChanged = applicabilityScope != old.applicabilityScope;
    if (scopeChanged) body['applicabilityScope'] = applicabilityScope.api;
    final products = applicabilityScope == CouponScope.products
        ? productIds
        : <int>[];
    if (scopeChanged || !_sameIds(products, old.products)) {
      body['productIds'] = products;
    }
    final categories = applicabilityScope == CouponScope.categories
        ? categoryIds
        : <int>[];
    if (scopeChanged || !_sameIds(categories, old.categories)) {
      body['categoryIds'] = categories;
    }
    final people = specificCustomers ? customerIds : <int>[];
    if (specificCustomers != old.specificCustomers ||
        !_sameIds(people, old.customers)) {
      body['customerEligibility'] = specificCustomers
          ? 'SPECIFIC_CUSTOMERS'
          : 'ALL_CUSTOMERS';
      body['customerIds'] = people;
    }
    return body;
  }
}

bool _sameMoney(String a, String b) {
  final x = num.tryParse(a), y = num.tryParse(b);
  return x != null && y != null ? x == y : a == b;
}

bool _sameIds(List<int> ids, List<CouponTarget> old) {
  final a = {...ids}, b = {for (final t in old) t.id};
  return a.length == b.length && a.containsAll(b);
}

/// A coupon's use, as the API counts it.
class CouponStatistics {
  const CouponStatistics({
    required this.reserved,
    required this.redeemed,
    required this.released,
    required this.expired,
    required this.usageCount,
    this.totalUsageLimit,
    this.remainingUses,
    required this.customerCount,
    required this.redeemedDiscountTotal,
    required this.redeemedShippingDiscountTotal,
    required this.reservedDiscountTotal,
    required this.reservedShippingDiscountTotal,
    this.lastRedeemedAt,
  });

  final int reserved, redeemed, released, expired, usageCount, customerCount;
  final int? totalUsageLimit, remainingUses;
  final String redeemedDiscountTotal, redeemedShippingDiscountTotal;
  final String reservedDiscountTotal, reservedShippingDiscountTotal;
  final DateTime? lastRedeemedAt;

  /// Whether the coupon has ever been used, so its code and type are fixed.
  bool get everUsed => reserved + redeemed + released + expired > 0;
}

class RedemptionLine {
  const RedemptionLine({
    required this.productId,
    required this.variantId,
    required this.quantity,
    required this.lineSubtotal,
    required this.discountAmount,
  });
  final int productId, variantId, quantity;
  final String lineSubtotal, discountAmount;
}

class CouponRedemption {
  const CouponRedemption({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.customerName,
    this.customerEmail,
    required this.status,
    required this.discountAmount,
    required this.shippingDiscountAmount,
    required this.reservedAt,
    this.redeemedAt,
    this.lines = const [],
  });

  final String id, orderNumber, customerName, status;
  final String? customerEmail;
  final int orderId;
  final String discountAmount, shippingDiscountAmount;
  final DateTime? reservedAt, redeemedAt;
  final List<RedemptionLine> lines;
}

/// Labels of a redemption's status.
const redemptionStatusLabels = {
  'RESERVED': 'Reserved',
  'REDEEMED': 'Redeemed',
  'RELEASED': 'Released',
  'EXPIRED': 'Expired',
};
