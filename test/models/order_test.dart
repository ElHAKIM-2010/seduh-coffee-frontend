import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/models/order.dart';

void main() {
  test('parses created order when items omit order_id', () {
    final order = Order.fromJson({
      'id': '77',
      'user_id': 9,
      'order_type': 'dine_in',
      'table_number': 'A12',
      'total_price': '32000',
      'payment_method': 'qris',
      'payment_status': 'unpaid',
      'payment_proof_url': null,
      'order_status': 'waiting',
      'notes': 'Kurang manis',
      'created_at': '2026-11-28T10:30:00.000Z',
      'customer_name': 'Rani',
      'customer_email': 'rani@example.com',
      'items': [
        {
          'id': 1,
          'menu_id': 3,
          'menu_name': 'Americano',
          'quantity': '2',
          'price': '16000',
          'subtotal': '32000',
        },
      ],
    });

    expect(order.id, 77);
    expect(order.userId, 9);
    expect(order.orderType, OrderType.dineIn);
    expect(order.tableNumber, 'A12');
    expect(order.paymentMethod, PaymentMethod.qris);
    expect(order.paymentStatus, PaymentStatus.unpaid);
    expect(order.orderStatus, OrderStatus.waiting);
    expect(order.totalPrice, 32000);
    expect(order.customerName, 'Rani');
    expect(order.customerEmail, 'rani@example.com');
    expect(order.customerLabel, 'Rani');
    expect(order.items.single.orderId, isNull);
    expect(order.items.single.menuName, 'Americano');
    expect(order.items.single.subtotal, 32000);
  });

  test('parses created order when the server returns order_id instead of id', () {
    final order = Order.fromJson({
      'order_id': 91,
      'user_id': '5',
      'order_type': 'takeaway',
      'table_number': null,
      'total_price': '18000',
      'payment_method': 'cash',
      'payment_status': 'unpaid',
      'payment_proof_url': null,
      'order_status': 'waiting',
      'notes': null,
      'items': const [],
    });

    expect(order.id, 91);
    expect(order.userId, 5);
    expect(order.orderType, OrderType.takeaway);
    expect(order.paymentStatus, PaymentStatus.unpaid);
    expect(order.items, isEmpty);
  });

  test('parses delivery order and new order statuses', () {
    final order = Order.fromJson({
      'id': 92,
      'user_id': 5,
      'order_type': 'delivery',
      'table_number': null,
      'recipient_name': 'Budi',
      'recipient_phone': '081234567890',
      'delivery_address': 'Jl. Merdeka No. 10',
      'total_price': '18000',
      'payment_method': 'cash',
      'payment_status': 'unpaid',
      'payment_proof_url': null,
      'order_status': 'delivering',
      'notes': null,
      'items': const [],
    });

    expect(order.orderType, OrderType.delivery);
    expect(order.orderType.label, 'Delivery');
    expect(order.recipientName, 'Budi');
    expect(order.recipientPhone, '081234567890');
    expect(order.deliveryAddress, 'Jl. Merdeka No. 10');
    expect(order.orderStatus, OrderStatus.delivering);
    expect(OrderStatus.packed.label, 'Dikemas');
    expect(OrderStatus.delivering.label, 'Diantar');
    expect(OrderStatus.delivering.wire, 'delivering');
  });

  test('limits delivery status to delivery orders', () {
    expect(
      allowedOrderStatusTransitions(OrderStatus.packed, OrderType.delivery),
      contains(OrderStatus.delivering),
    );
    expect(
      allowedOrderStatusTransitions(OrderStatus.packed, OrderType.takeaway),
      contains(OrderStatus.ready),
    );
    expect(
      allowedOrderStatusTransitions(OrderStatus.packed, OrderType.takeaway),
      isNot(contains(OrderStatus.delivering)),
    );
  });

  test('parses pending payment and preserves wire values', () {
    final payment = PendingPayment.fromJson({
      'order_id': '88',
      'user_id': '4',
      'customer_name': 'Rani',
      'customer_email': 'rani@example.com',
      'total_price': '22000',
      'payment_method': 'transfer',
      'payment_proof_url': 'https://example.com/proof.jpg',
      'created_at': '2026-11-28T11:00:00.000Z',
    });

    expect(payment.orderId, 88);
    expect(payment.customerName, 'Rani');
    expect(payment.totalPrice, 22000);
    expect(payment.paymentMethod, PaymentMethod.transfer);
    expect(payment.proofUrl, 'https://example.com/proof.jpg');
    expect(OrderType.takeaway.wire, 'takeaway');
    expect(PaymentStatus.rejected.wire, 'rejected');
    expect(OrderStatus.ready.wire, 'ready');
  });

  test('parses rejected payment history entry', () {
    final entry = PaymentHistoryEntry.fromJson({
      'order_id': '42',
      'user_id': '7',
      'customer_name': 'Budi',
      'customer_email': 'budi@example.com',
      'total_price': '18000.00',
      'payment_method': 'qris',
      'payment_status': 'rejected',
      'payment_proof_url': 'https://example.com/proof.jpg',
      'order_status': 'waiting',
      'created_at': '2026-11-28T10:00:00.000Z',
      'verified_at': '2026-11-28T11:00:00.000Z',
      'verified_by': 'Admin Seduh',
    });

    expect(entry.orderId, 42);
    expect(entry.paymentStatus, PaymentStatus.rejected);
    expect(entry.orderStatus, OrderStatus.waiting);
    expect(entry.proofUrl, 'https://example.com/proof.jpg');
    expect(entry.verifiedBy, 'Admin Seduh');
    expect(entry.verifiedAt, DateTime.parse('2026-11-28T11:00:00.000Z'));
  });
}
