import '../../../../core/format.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../domain/entities/order_detail.dart';

double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;

OrderAddress _address(Map<String, dynamic> j) {
  String? s(String k) {
    final v = j[k] as String?;
    return v == null || v.trim().isEmpty ? null : v.trim();
  }

  int? n(String k) => (j[k] as num?)?.toInt();

  return OrderAddress(
    addressType: AddressType.fromCode(n('addressType')),
    fullName: s('fullName') ?? '',
    email: s('email'),
    phone: s('phone'),
    districtId: n('districtId'),
    districtName: s('districtName'),
    cityId: n('cityId'),
    cityName: s('cityName'),
    streetAddress: s('streetAddress'),
    zipPostalCode: s('zipPostalCode'),
  );
}

OrderDetail orderDetailFromJson(Map<String, dynamic> j) => OrderDetail(
  orderId: (j['orderId'] as num).toInt(),
  customOrderNumber: j['customOrderNumber'] as String,
  customerId: (j['customerId'] as num?)?.toInt(),
  customerEmail: j['customerEmail'] as String?,
  orderStatus: j['orderStatus'] as String,
  paymentStatus: j['paymentStatus'] as String,
  shippingStatus: j['shippingStatus'] as String,
  paymentMethodName: (j['paymentMethodName'] as String?) ?? '',
  shippingMethodName: (j['shippingMethodName'] as String?) ?? '',
  shippingAddress: _address(j['shippingAddress'] as Map<String, dynamic>),
  billingAddress: _address(j['billingAddress'] as Map<String, dynamic>),
  items: [
    for (final i
        in (j['items'] as List? ?? const []).cast<Map<String, dynamic>>())
      OrderLine(
        variantId: (i['variantId'] as num).toInt(),
        catalogProductId: (i['catalogProductId'] as num?)?.toInt(),
        variantTitle: (i['variantTitle'] as String?) ?? '',
        sku: i['sku'] as String?,
        selectedAttributes: _selected(i['selectedAttributes']),
        quantity: (i['quantity'] as num).toInt(),
        unitPrice: _d(i['unitPrice']),
        regularPrice: i['regularPrice'] == null ? null : _d(i['regularPrice']),
        subTotal: _d(i['subTotal']),
        discount: _d(i['discount']),
      ),
  ],
  orderSubtotal: _d(j['orderSubtotal']),
  orderSubTotalDiscount: _d(j['orderSubTotalDiscount']),
  orderShipping: _d(j['orderShipping']),
  paymentMethodAdditionalFee: _d(j['paymentMethodAdditionalFee']),
  orderDiscount: _d(j['orderDiscount']),
  orderTotal: _d(j['orderTotal']),
  discounts: [
    for (final d
        in (j['discounts'] as List? ?? const []).cast<Map<String, dynamic>>())
      OrderDiscount(
        name: d['name'] as String,
        couponCode: d['couponCode'] as String?,
        amount: _d(d['amount']),
      ),
  ],
  customerNote: j['customerNote'] as String?,
  notes: [
    for (final n
        in (j['notes'] as List? ?? const []).cast<Map<String, dynamic>>())
      OrderNote(
        note: n['note'] as String,
        displayToCustomer: (n['displayToCustomer'] as bool?) ?? false,
        createdAt: parseDate(n['createdAt']),
      ),
  ],
  createdAt: parseDate(j['createdAt']),
  confirmedAt: parseDate(j['confirmedAt']),
  processingAt: parseDate(j['processingAt']),
  shippedAt: parseDate(j['shippedAt']),
  deliveredAt: parseDate(j['deliveredAt']),
  cancelledAt: parseDate(j['cancelledAt']),
  updatedAt: parseDate(j['updatedAt']),
  editable: (j['editable'] as bool?) ?? false,
);

/// The line's chosen options as text. Accepts a list of strings, a list of
/// `{name, value}` objects, or a `{name: value}` map.
String _selected(Object? v) {
  String one(Object? e) {
    if (e is Map) {
      final n = e['attributeName'] ?? e['name'] ?? e['attribute'];
      final x = e['valueName'] ?? e['value'] ?? e['label'];
      return [?n, ?x].join(': ');
    }
    return '$e';
  }

  if (v is List) return v.map(one).where((s) => s.isNotEmpty).join(', ');
  if (v is Map) return v.entries.map((e) => '${e.key}: ${e.value}').join(', ');
  return v == null ? '' : '$v';
}

Map<String, dynamic> orderItemsEditToJson(OrderItemsEdit e) => {
  'updatedAt': e.updatedAt.toUtc().toIso8601String(),
  'items': [
    for (final l in e.lines)
      {
        'variantId': l.variantId,
        'quantity': l.quantity,
        'unitPrice': ?l.unitPrice,
      },
  ],
  if (e.recalculateShipping) 'recalculateShipping': true,
  'orderShipping': ?e.orderShipping,
  if (e.note != null) ...{
    'note': e.note,
    'displayNoteToCustomer': e.displayNoteToCustomer,
  },
};
