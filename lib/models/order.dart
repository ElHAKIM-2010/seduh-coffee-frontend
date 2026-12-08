enum OrderType { dineIn, takeaway, delivery }

extension OrderTypeValue on OrderType {
  String get wire => switch (this) {
    OrderType.dineIn => 'dine_in',
    OrderType.takeaway => 'takeaway',
    OrderType.delivery => 'delivery',
  };

  String get label => switch (this) {
    OrderType.dineIn => 'Dine-in',
    OrderType.takeaway => 'Takeaway',
    OrderType.delivery => 'Delivery',
  };

  bool get requiresAddress => this == OrderType.delivery;
}

OrderType orderTypeFromWire(String? value) {
  return switch (value) {
    'dine_in' => OrderType.dineIn,
    'delivery' => OrderType.delivery,
    _ => OrderType.takeaway,
  };
}

enum PaymentMethod { cash, qris, transfer }

extension PaymentMethodValue on PaymentMethod {
  String get wire => switch (this) {
    PaymentMethod.cash => 'cash',
    PaymentMethod.qris => 'qris',
    PaymentMethod.transfer => 'transfer',
  };

  String get label => switch (this) {
    PaymentMethod.cash => 'Tunai',
    PaymentMethod.qris => 'QRIS',
    PaymentMethod.transfer => 'Transfer',
  };
}

PaymentMethod paymentMethodFromWire(String? value) {
  return switch (value) {
    'qris' => PaymentMethod.qris,
    'transfer' => PaymentMethod.transfer,
    _ => PaymentMethod.cash,
  };
}

enum PaymentStatus { unpaid, pending, paid, rejected }

extension PaymentStatusValue on PaymentStatus {
  String get wire => switch (this) {
    PaymentStatus.unpaid => 'unpaid',
    PaymentStatus.pending => 'pending',
    PaymentStatus.paid => 'paid',
    PaymentStatus.rejected => 'rejected',
  };

  String get label => switch (this) {
    PaymentStatus.unpaid => 'Belum bayar',
    PaymentStatus.pending => 'Menunggu verifikasi',
    PaymentStatus.paid => 'Lunas',
    PaymentStatus.rejected => 'Ditolak',
  };
}

PaymentStatus paymentStatusFromWire(String? value) {
  return switch (value) {
    'pending' => PaymentStatus.pending,
    'paid' => PaymentStatus.paid,
    'rejected' => PaymentStatus.rejected,
    _ => PaymentStatus.unpaid,
  };
}

enum OrderStatus {
  waiting,
  processing,
  packed,
  ready,
  delivering,
  completed,
  cancelled,
}

extension OrderStatusValue on OrderStatus {
  String get wire => switch (this) {
    OrderStatus.waiting => 'waiting',
    OrderStatus.processing => 'processing',
    OrderStatus.packed => 'packed',
    OrderStatus.ready => 'ready',
    OrderStatus.delivering => 'delivering',
    OrderStatus.completed => 'completed',
    OrderStatus.cancelled => 'cancelled',
  };

  String get label => switch (this) {
    OrderStatus.waiting => 'Menunggu',
    OrderStatus.processing => 'Diproses',
    OrderStatus.packed => 'Dikemas',
    OrderStatus.ready => 'Siap diambil',
    OrderStatus.delivering => 'Diantar',
    OrderStatus.completed => 'Selesai',
    OrderStatus.cancelled => 'Dibatalkan',
  };
}

OrderStatus orderStatusFromWire(String? value) {
  return switch (value) {
    'processing' => OrderStatus.processing,
    'packed' => OrderStatus.packed,
    'ready' => OrderStatus.ready,
    'delivering' => OrderStatus.delivering,
    'completed' => OrderStatus.completed,
    'cancelled' => OrderStatus.cancelled,
    _ => OrderStatus.waiting,
  };
}

/// Status berikutnya yang boleh dipilih admin dari status [current].
/// "Diantar" hanya tersedia untuk pesanan delivery, sedangkan "Siap diambil"
/// hanya untuk dine-in/takeaway.
List<OrderStatus> allowedOrderStatusTransitions(
  OrderStatus current,
  OrderType orderType,
) {
  return switch (current) {
    OrderStatus.waiting => [OrderStatus.processing, OrderStatus.cancelled],
    OrderStatus.processing => [OrderStatus.packed, OrderStatus.cancelled],
    OrderStatus.packed => orderType == OrderType.delivery
        ? [OrderStatus.delivering, OrderStatus.cancelled]
        : [OrderStatus.ready, OrderStatus.cancelled],
    OrderStatus.ready => [OrderStatus.completed, OrderStatus.cancelled],
    OrderStatus.delivering => [OrderStatus.completed, OrderStatus.cancelled],
    OrderStatus.completed => [],
    OrderStatus.cancelled => [],
  };
}

class OrderInputItem {
  final int menuId;
  final int quantity;

  const OrderInputItem({required this.menuId, required this.quantity});

  Map<String, dynamic> toJson() => {'menu_id': menuId, 'quantity': quantity};
}

class OrderItem {
  final int? id;
  final int? orderId;
  final int? menuId;
  final String menuName;
  final int quantity;
  final double price;
  final double subtotal;

  const OrderItem({
    required this.id,
    required this.orderId,
    required this.menuId,
    required this.menuName,
    required this.quantity,
    required this.price,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] == null ? null : int.parse(json['id'].toString()),
      orderId: json['order_id'] == null
          ? null
          : int.parse(json['order_id'].toString()),
      menuId: json['menu_id'] == null
          ? null
          : int.parse(json['menu_id'].toString()),
      menuName: json['menu_name'].toString(),
      quantity: int.parse(json['quantity'].toString()),
      price: double.parse(json['price'].toString()),
      subtotal: double.parse(json['subtotal'].toString()),
    );
  }
}

class Order {
  final int id;
  final int userId;
  final OrderType orderType;
  final String? tableNumber;
  final String? recipientName;
  final String? recipientPhone;
  final String? deliveryAddress;
  final double totalPrice;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String? paymentProofUrl;
  final OrderStatus orderStatus;
  final String? notes;
  final DateTime createdAt;
  final List<OrderItem> items;
  final String? customerName;
  final String? customerEmail;

  const Order({
    required this.id,
    required this.userId,
    required this.orderType,
    required this.tableNumber,
    this.recipientName,
    this.recipientPhone,
    this.deliveryAddress,
    required this.totalPrice,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.paymentProofUrl,
    required this.orderStatus,
    required this.notes,
    required this.createdAt,
    required this.items,
    this.customerName,
    this.customerEmail,
  });

  String get customerLabel {
    final name = customerName?.trim();
    return name == null || name.isEmpty ? 'Customer #$userId' : name;
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawId = json['id'] ?? json['order_id'];

    return Order(
      id: int.parse(rawId.toString()),
      userId: int.parse(json['user_id'].toString()),
      orderType: orderTypeFromWire(json['order_type']?.toString()),
      tableNumber: json['table_number']?.toString(),
      recipientName: json['recipient_name']?.toString(),
      recipientPhone: json['recipient_phone']?.toString(),
      deliveryAddress: json['delivery_address']?.toString(),
      totalPrice: double.parse(json['total_price'].toString()),
      paymentMethod: paymentMethodFromWire(json['payment_method']?.toString()),
      paymentStatus: paymentStatusFromWire(json['payment_status']?.toString()),
      paymentProofUrl: json['payment_proof_url']?.toString(),
      orderStatus: orderStatusFromWire(json['order_status']?.toString()),
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => OrderItem.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
      customerName: json['customer_name']?.toString(),
      customerEmail: json['customer_email']?.toString(),
    );
  }
}

class PendingPayment {
  final int orderId;
  final int userId;
  final String customerName;
  final String customerEmail;
  final double totalPrice;
  final PaymentMethod paymentMethod;
  final String proofUrl;
  final DateTime createdAt;

  const PendingPayment({
    required this.orderId,
    required this.userId,
    required this.customerName,
    required this.customerEmail,
    required this.totalPrice,
    required this.paymentMethod,
    required this.proofUrl,
    required this.createdAt,
  });

  factory PendingPayment.fromJson(Map<String, dynamic> json) {
    return PendingPayment(
      orderId: int.parse(json['order_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      customerName: json['customer_name'].toString(),
      customerEmail: json['customer_email'].toString(),
      totalPrice: double.parse(json['total_price'].toString()),
      paymentMethod: paymentMethodFromWire(json['payment_method']?.toString()),
      proofUrl: json['payment_proof_url'].toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class PaymentHistoryEntry {
  final int orderId;
  final int userId;
  final String customerName;
  final String customerEmail;
  final double totalPrice;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String? proofUrl;
  final OrderStatus orderStatus;
  final DateTime createdAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;

  const PaymentHistoryEntry({
    required this.orderId,
    required this.userId,
    required this.customerName,
    required this.customerEmail,
    required this.totalPrice,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.proofUrl,
    required this.orderStatus,
    required this.createdAt,
    required this.verifiedAt,
    required this.verifiedBy,
  });

  factory PaymentHistoryEntry.fromJson(Map<String, dynamic> json) {
    final rawVerifiedAt = json['verified_at']?.toString();

    return PaymentHistoryEntry(
      orderId: int.parse(json['order_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      customerName: json['customer_name']?.toString() ?? '',
      customerEmail: json['customer_email']?.toString() ?? '',
      totalPrice: double.parse(json['total_price'].toString()),
      paymentMethod: paymentMethodFromWire(json['payment_method']?.toString()),
      paymentStatus: paymentStatusFromWire(json['payment_status']?.toString()),
      proofUrl: json['payment_proof_url']?.toString(),
      orderStatus: orderStatusFromWire(json['order_status']?.toString()),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      verifiedAt:
          rawVerifiedAt == null || rawVerifiedAt.isEmpty
              ? null
              : DateTime.tryParse(rawVerifiedAt),
      verifiedBy: json['verified_by']?.toString(),
    );
  }
}
