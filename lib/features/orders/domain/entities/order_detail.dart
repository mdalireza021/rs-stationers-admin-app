import '../../../addresses/domain/entities/address_input.dart';

class OrderAddress {
  const OrderAddress({
    required this.addressType,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.districtId,
    required this.districtName,
    required this.cityId,
    required this.cityName,
    required this.streetAddress,
    required this.zipPostalCode,
  });

  final AddressType addressType;
  final String fullName;
  final String? email;

  /// Null when the store does not ask for one.
  final String? phone;
  final int? districtId;
  final String? districtName;
  final int? cityId;
  final String? cityName;
  final String? streetAddress;
  final String? zipPostalCode;

  /// Street, "city, district" and zip code, in reading order.
  List<String> get lines => [
    ?streetAddress,
    [?cityName, ?districtName].join(', '),
    ?zipPostalCode,
  ].where((l) => l.isNotEmpty).toList();

  AddressInput toInput() => AddressInput(
    addressType: addressType,
    fullName: fullName,
    email: email,
    phone: phone,
    districtId: districtId,
    cityId: cityId,
    streetAddress: streetAddress,
    zipPostalCode: zipPostalCode,
  );
}

class OrderLine {
  const OrderLine({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.attributeInfo,
    required this.quantity,
    required this.unitPrice,
    required this.subTotal,
    required this.discount,
  });

  final int productId;
  final String productName;
  final String? sku;
  final String attributeInfo;
  final int quantity;
  final double unitPrice;
  final double subTotal;
  final double discount;
}

class OrderNote {
  const OrderNote({
    required this.note,
    required this.displayToCustomer,
    required this.createdAt,
  });

  final String note;
  final bool displayToCustomer;
  final DateTime? createdAt;
}

class OrderDiscount {
  const OrderDiscount({
    required this.name,
    required this.couponCode,
    required this.amount,
  });

  final String name;
  final String? couponCode;
  final double amount;
}

/// A state change an administrator can make to an order (`POST /admin/orders/{id}/<path>`).
enum OrderAction {
  process('process', 'Start processing'),
  ship('ship', 'Mark shipped'),
  deliver('deliver', 'Mark delivered'),
  markPaid('markpaid', 'Mark paid'),
  returned('return', 'Mark returned'),
  cancel('cancel', 'Cancel order');

  const OrderAction(this.path, this.label);
  final String path;
  final String label;

  bool get isDestructive => this == cancel || this == returned;
}

class OrderDetail {
  const OrderDetail({
    required this.orderId,
    required this.customOrderNumber,
    required this.customerId,
    required this.customerEmail,
    required this.orderStatus,
    required this.paymentStatus,
    required this.shippingStatus,
    required this.paymentMethodName,
    required this.shippingMethodName,
    required this.shippingAddress,
    required this.billingAddress,
    required this.items,
    required this.orderSubtotal,
    required this.orderSubTotalDiscount,
    required this.orderShipping,
    required this.paymentMethodAdditionalFee,
    required this.orderDiscount,
    required this.orderTotal,
    required this.discounts,
    required this.customerNote,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.editable,
  });

  final int orderId;
  final String customOrderNumber;
  final int? customerId;
  final String? customerEmail;
  final String orderStatus;
  final String paymentStatus;
  final String shippingStatus;
  final String paymentMethodName;
  final String shippingMethodName;
  final OrderAddress shippingAddress;
  final OrderAddress billingAddress;
  final List<OrderLine> items;
  final double orderSubtotal;
  final double orderSubTotalDiscount;
  final double orderShipping;
  final double paymentMethodAdditionalFee;
  final double orderDiscount;
  final double orderTotal;
  final List<OrderDiscount> discounts;
  final String? customerNote;
  final List<OrderNote> notes;
  final DateTime? createdAt;

  /// Send back with an edit; the server refuses the edit (409) if the order changed since.
  final DateTime? updatedAt;
  final bool editable;

  /// Actions worth offering. A hint only: the server has the final say (409).
  List<OrderAction> get availableActions {
    final open = orderStatus == 'Pending' || orderStatus == 'Processing';
    if (!open) return const [];
    final shipped = shippingStatus == 'Shipped';
    return [
      if (orderStatus == 'Pending') OrderAction.process,
      if (shippingStatus == 'NotYetShipped') OrderAction.ship,
      if (shipped) OrderAction.deliver,
      if (paymentStatus == 'Pending') OrderAction.markPaid,
      if (shipped) OrderAction.returned,
      if (editable) OrderAction.cancel,
    ];
  }
}
