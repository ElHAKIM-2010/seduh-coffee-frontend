import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:frontendseduhcoffe/config/app_theme.dart';
import 'package:frontendseduhcoffe/models/order.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_payments_screen.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/order_service.dart';
import 'package:frontendseduhcoffe/services/payment_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOrderService extends OrderService {
  final List<PendingPayment> payments;
  int? updatedOrderId;
  PaymentStatus? updatedStatus;

  _FakeOrderService(SessionStorage session, this.payments)
    : super(ApiClient(session));

  @override
  Future<void> updatePaymentStatus(int id, PaymentStatus status) async {
    updatedOrderId = id;
    updatedStatus = status;
    payments.removeWhere((payment) => payment.orderId == id);
  }
}

class _FakePaymentService extends PaymentService {
  final List<PendingPayment> payments;
  final List<PaymentHistoryEntry> history;

  _FakePaymentService(
    SessionStorage session,
    this.payments, [
    this.history = const [],
  ]) : super(ApiClient(session));

  @override
  Future<List<PendingPayment>> fetchPendingPayments() async =>
      List<PendingPayment>.of(payments);

  @override
  Future<List<PaymentHistoryEntry>> fetchPaymentHistory({
    PaymentStatus? status,
    int limit = 50,
  }) async => List<PaymentHistoryEntry>.of(history);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('admin can approve a pending payment', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final session = SessionStorage();
    await session.load();
    final payments = [
      PendingPayment(
        orderId: 88,
        userId: 4,
        customerName: 'Rani',
        customerEmail: 'rani@example.com',
        totalPrice: 22000,
        paymentMethod: PaymentMethod.qris,
        proofUrl: 'https://example.com/proof.jpg',
        createdAt: DateTime(2026, 11, 28, 11),
      ),
    ];
    final orderService = _FakeOrderService(session, payments);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<OrderService>.value(value: orderService),
          Provider<PaymentService>.value(
            value: _FakePaymentService(session, payments),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminPaymentsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesanan #88'), findsOneWidget);
    await tester.ensureVisible(find.text('Setujui'));
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(find.text('Setujui pembayaran?'), findsOneWidget);
    await tester.tap(find.text('Ya, lanjut'));
    await tester.pumpAndSettle();

    expect(orderService.updatedOrderId, 88);
    expect(orderService.updatedStatus, PaymentStatus.paid);
    expect(find.text('Gak ada pembayaran pending'), findsOneWidget);
  });

  testWidgets('admin can see rejected payments in history', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final session = SessionStorage();
    await session.load();
    final history = [
      PaymentHistoryEntry(
        orderId: 91,
        userId: 4,
        customerName: 'Rani',
        customerEmail: 'rani@example.com',
        totalPrice: 22000,
        paymentMethod: PaymentMethod.transfer,
        paymentStatus: PaymentStatus.rejected,
        proofUrl: 'https://example.com/proof.jpg',
        orderStatus: OrderStatus.waiting,
        createdAt: DateTime(2026, 11, 28, 11),
        verifiedAt: DateTime(2026, 11, 28, 12),
        verifiedBy: 'Admin Seduh',
      ),
    ];

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<OrderService>.value(
            value: _FakeOrderService(session, []),
          ),
          Provider<PaymentService>.value(
            value: _FakePaymentService(session, const [], history),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminPaymentsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('Pesanan #91'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.text('Rani'), findsOneWidget);
    expect(find.textContaining('Admin Seduh'), findsOneWidget);
  });
}
