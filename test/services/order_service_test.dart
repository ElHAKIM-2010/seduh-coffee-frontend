import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/models/order.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/order_service.dart';
import 'package:frontendseduhcoffe/services/payment_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SessionStorage session;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    session = SessionStorage();
    await session.load();
  });

  test('creates order with backend field names and trims text', () async {
    late http.Request capturedRequest;
    final service = OrderService(
      ApiClient(
        session,
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 77,
                'user_id': 9,
                'order_type': 'takeaway',
                'table_number': null,
                'total_price': 32000,
                'payment_method': 'qris',
                'payment_status': 'unpaid',
                'payment_proof_url': null,
                'order_status': 'waiting',
                'notes': 'Kurang manis',
                'created_at': '2026-11-28T10:30:00.000Z',
                'items': [],
              },
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final order = await service.createOrder(
      orderType: OrderType.takeaway,
      paymentMethod: PaymentMethod.qris,
      notes: '  Kurang manis  ',
      items: const [OrderInputItem(menuId: 3, quantity: 2)],
    );

    expect(order.id, 77);
    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/orders');
    expect(jsonDecode(capturedRequest.body), {
      'order_type': 'takeaway',
      'table_number': null,
      'recipient_name': null,
      'recipient_phone': null,
      'delivery_address': null,
      'payment_method': 'qris',
      'notes': 'Kurang manis',
      'items': [
        {'menu_id': 3, 'quantity': 2},
      ],
    });
  });

  test('sends delivery recipient and trims address fields', () async {
    late http.Request capturedRequest;
    final service = OrderService(
      ApiClient(
        session,
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 78,
                'user_id': 9,
                'order_type': 'delivery',
                'table_number': null,
                'recipient_name': 'Budi',
                'recipient_phone': '081234567890',
                'delivery_address': 'Jl. Merdeka No. 10',
                'total_price': 16000,
                'payment_method': 'cash',
                'payment_status': 'unpaid',
                'payment_proof_url': null,
                'order_status': 'waiting',
                'notes': null,
                'created_at': '2026-11-28T10:30:00.000Z',
                'items': [],
              },
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final order = await service.createOrder(
      orderType: OrderType.delivery,
      recipientName: '  Budi  ',
      recipientPhone: ' 081234567890 ',
      deliveryAddress: '  Jl. Merdeka No. 10  ',
      paymentMethod: PaymentMethod.cash,
      items: const [OrderInputItem(menuId: 3, quantity: 1)],
    );

    expect(order.orderType, OrderType.delivery);
    expect(order.recipientName, 'Budi');
    expect(order.deliveryAddress, 'Jl. Merdeka No. 10');
    expect(jsonDecode(capturedRequest.body), {
      'order_type': 'delivery',
      'table_number': null,
      'recipient_name': 'Budi',
      'recipient_phone': '081234567890',
      'delivery_address': 'Jl. Merdeka No. 10',
      'payment_method': 'cash',
      'notes': null,
      'items': [
        {'menu_id': 3, 'quantity': 1},
      ],
    });
  });

  test('updates order and payment statuses through PATCH', () async {
    final requests = <http.Request>[];
    final service = OrderService(
      ApiClient(
        session,
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({'success': true}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await service.updateOrderStatus(77, OrderStatus.ready);
    await service.updatePaymentStatus(77, PaymentStatus.paid);

    expect(requests, hasLength(2));
    expect(requests[0].method, 'PATCH');
    expect(requests[0].url.path, '/api/orders/77/status');
    expect(jsonDecode(requests[0].body), {'order_status': 'ready'});
    expect(requests[1].method, 'PATCH');
    expect(requests[1].url.path, '/api/orders/77/payment-status');
    expect(jsonDecode(requests[1].body), {'payment_status': 'paid'});
  });

  test('submits payment proof URL', () async {
    late http.Request capturedRequest;
    final service = PaymentService(
      ApiClient(
        session,
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'success': true}),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await service.submitProof(
      orderId: 77,
      proofUrl: '  https://example.com/proof.jpg  ',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/payments/proof');
    expect(jsonDecode(capturedRequest.body), {
      'order_id': 77,
      'payment_proof_url': 'https://example.com/proof.jpg',
    });
  });
}
