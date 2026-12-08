import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:frontendseduhcoffe/models/menu.dart';
import 'package:frontendseduhcoffe/models/order.dart';
import 'package:frontendseduhcoffe/models/user.dart';
import 'package:frontendseduhcoffe/providers/auth_provider.dart';
import 'package:frontendseduhcoffe/providers/cart_provider.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_dashboard_screen.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_home_screen.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_orders_screen.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_payments_screen.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_shell.dart';
import 'package:frontendseduhcoffe/screens/customer/account_screen.dart';
import 'package:frontendseduhcoffe/screens/customer/cart_screen.dart';
import 'package:frontendseduhcoffe/screens/customer/customer_shell.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/auth_service.dart';
import 'package:frontendseduhcoffe/services/menu_service.dart';
import 'package:frontendseduhcoffe/services/order_service.dart';
import 'package:frontendseduhcoffe/services/payment_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:frontendseduhcoffe/services/table_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService extends AuthService {
  final String role;

  _FakeAuthService(SessionStorage session, this.role)
    : super(
        ApiClient(
          session,
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        session,
      );

  @override
  bool get hasSession => false;

  @override
  Future<AppUser> login(String email, String password) async {
    return AppUser(id: 9, name: 'Seduh User', email: email, role: role);
  }
}

class _FakeMenuService extends MenuService {
  final List<MenuItem> menus;

  _FakeMenuService(this.menus, SessionStorage session)
    : super(ApiClient(session));

  @override
  Future<List<MenuItem>> fetchMenus() async => menus;
}

class _FakeOrderService extends OrderService {
  _FakeOrderService(SessionStorage session) : super(ApiClient(session));

  @override
  Future<List<Order>> fetchOrders() async => [];
}

class _FakePaymentService extends PaymentService {
  _FakePaymentService(SessionStorage session) : super(ApiClient(session));

  @override
  Future<List<PendingPayment>> fetchPendingPayments() async => [];
}

Future<CartProvider> _pumpShell(
  WidgetTester tester,
  Widget shell,
  String role,
) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final session = SessionStorage();
  await session.load();
  final auth = AuthProvider(_FakeAuthService(session, role));
  await auth.login('seduh@example.com', 'rahasia123');
  final cart = CartProvider();
  final menus = [
    MenuItem(
      id: 1,
      name: 'Americano',
      description: 'Kopi hitam klasik',
      price: 16000,
      imageUrl: null,
      category: 'Coffee',
      isAvailable: true,
      createdAt: null,
    ),
  ];

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<CartProvider>.value(value: cart),
        Provider<MenuService>.value(value: _FakeMenuService(menus, session)),
        Provider<OrderService>.value(value: _FakeOrderService(session)),
        Provider<PaymentService>.value(value: _FakePaymentService(session)),
        Provider<TableService>.value(value: TableService(ApiClient(session))),
      ],
      child: MaterialApp(home: shell),
    ),
  );
  await tester.pumpAndSettle();
  return cart;
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('customer bottom navigation opens cart and account', (
    tester,
  ) async {
    final cart = await _pumpShell(tester, const CustomerShell(), 'customer');

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Pesanan'), findsOneWidget);

    cart.add(
      MenuItem(
        id: 1,
        name: 'Americano',
        description: null,
        price: 16000,
        imageUrl: null,
        category: 'Coffee',
        isAvailable: true,
        createdAt: null,
      ),
    );
    await tester.pump();

    expect(
      find.descendant(of: find.byType(NavigationBar), matching: find.text('1')),
      findsOneWidget,
    );

    await _openTab(tester, 'Keranjang');
    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.text('Americano'), findsOneWidget);

    await _openTab(tester, 'Akun');
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('Seduh User'), findsOneWidget);
  });

  testWidgets('admin bottom navigation opens operational tabs', (tester) async {
    await _pumpShell(tester, const AdminShell(), 'admin');

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(AdminDashboardScreen), findsOneWidget);

    await _openTab(tester, 'Menu');
    expect(find.byType(AdminHomeScreen), findsOneWidget);

    await _openTab(tester, 'Pesanan');
    expect(find.byType(AdminOrdersScreen), findsOneWidget);

    await _openTab(tester, 'Pembayaran');
    expect(find.byType(AdminPaymentsScreen), findsOneWidget);
    expect(find.text('Gak ada pembayaran pending'), findsOneWidget);
  });
}
