import '../../../addresses/domain/entities/address_input.dart';
import 'order_step.dart';

export 'order_step.dart';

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
    this.variantId,
    this.variantTitle,
    this.attributes = const [],
  });

  /// 0 for a variant of the new catalog.
  final int productId;
  final int? variantId;
  final String? variantTitle;

  /// An old-catalog line's choices; sent back to keep the line when editing.
  final List<({int attributeId, List<int> valueIds})> attributes;
  final String productName;
  final String? sku;
  final String attributeInfo;
  final int quantity;
  final double unitPrice;
  final double subTotal;
  final double discount;
}

/// One line of an item edit: [variantId] for a new-catalog variant, else
/// [productId] with the line's [attributes].
class OrderLineInput {
  const OrderLineInput({
    this.productId,
    this.variantId,
    this.attributes = const [],
    required this.quantity,
    this.unitPrice,
  });

  final int? productId, variantId;
  final List<({int attributeId, List<int> valueIds})> attributes;
  final int quantity;

  /// Null keeps the price of a kept line and prices a new one now.
  final double? unitPrice;
}

class OrderItemsEdit {
  const OrderItemsEdit({
    required this.updatedAt,
    required this.lines,
    this.recalculateShipping = false,
    this.orderShipping,
    this.note,
    this.displayNoteToCustomer = false,
  });

  /// The order's `updatedAt` as read; the server refuses (409) a stale one.
  final DateTime updatedAt;

  /// Every line the order keeps or gets.
  final List<OrderLineInput> lines;
  final bool recalculateShipping, displayNoteToCustomer;
  final double? orderShipping;
  final String? note;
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
  confirm('confirm', 'Confirm order'),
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
    this.confirmedAt,
    this.processingAt,
    this.shippedAt,
    this.deliveredAt,
    this.cancelledAt,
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

  /// When the order reached each step; null if never recorded.
  final DateTime? confirmedAt;
  final DateTime? processingAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  /// Send back with an edit; the server refuses the edit (409) if the order changed since.
  final DateTime? updatedAt;
  final bool editable;

  OrderStep get step => orderStepOf(orderStatus, shippingStatus);

  bool get isPaid => paymentStatus == 'Paid';

  /// When the order reached [s], if it has.
  DateTime? reachedAt(OrderStep s) => switch (s) {
    OrderStep.placed => createdAt,
    OrderStep.confirmed => confirmedAt,
    OrderStep.processing => processingAt,
    OrderStep.delivering => shippedAt,
    OrderStep.delivered => deliveredAt,
    OrderStep.cancelled => cancelledAt,
  };

  /// Actions worth offering. Steps cannot be skipped, and a paid order cannot
  /// be cancelled or returned. A hint only: the server has the final say (409).
  List<OrderAction> get availableActions {
    if (orderStatus == 'Complete') return const [];
    final unpaid = paymentStatus == 'Pending';
    final canCancel = !isPaid;
    return [
      ...switch (step) {
        OrderStep.placed => [
          OrderAction.confirm,
          if (canCancel) OrderAction.cancel,
        ],
        OrderStep.confirmed => [
          OrderAction.process,
          if (canCancel) OrderAction.cancel,
        ],
        OrderStep.processing => [
          OrderAction.ship,
          if (canCancel) OrderAction.cancel,
        ],
        OrderStep.delivering => [
          OrderAction.deliver,
          if (canCancel) OrderAction.returned,
        ],
        OrderStep.delivered || OrderStep.cancelled => const <OrderAction>[],
      },
      if (unpaid && step != OrderStep.cancelled) OrderAction.markPaid,
    ];
  }
}
