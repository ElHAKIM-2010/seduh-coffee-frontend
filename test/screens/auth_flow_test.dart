import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:frontendseduhcoffe/app.dart';
import 'package:frontendseduhcoffe/models/menu.dart';
import 'package:frontendseduhcoffe/models/order.dart';
import 'package:frontendseduhcoffe/models/user.dart';
import 'package:frontendseduhcoffe/providers/auth_provider.dart';
import 'package:frontendseduhcoffe/providers/cart_provider.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_shell.dart';
import 'package:frontendseduhcoffe/screens/auth/login_screen.dart';
import 'package:frontendseduhcoffe/screens/customer/customer_home_screen.dart';
import 'package:frontendseduhcoffe/screens/customer/customer_shell.dart';
import 'package:frontendseduhcoffe/config/app_theme.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/auth_service.dart';
import 'package:frontendseduhcoffe/services/menu_service.dart';
import 'package:frontendseduhcoffe/services/order_service.dart';
import 'package:frontendseduhcoffe/services/payment_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:frontendseduhcoffe/services/table_service.dart';
import 'package:frontendseduhcoffe/widgets/auth_scaffold.dart';
import 'package:frontendseduhcoffe/widgets/primary_button.dart';
import 'package:frontendseduhcoffe/widgets/pressable_scale.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService extends AuthService {
  final String role;

  _FakeAuthService(SessionStorage session, {this.role = 'customer'})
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
    return AppUser(id: 9, name: 'Admin Seduh', email: email, role: role);
  }

  @override
  Future<AppUser> register(String name, String email, String password) async {
    return AppUser(id: 1, name: name, email: email, role: role);
  }
}

class _FakeMenuService extends MenuService {
  _FakeMenuService(SessionStorage session) : super(ApiClient(session));

  @override
  Future<List<MenuItem>> fetchMenus() async => [];
}

class _FakeOrderService extends OrderService {
  _FakeOrderService(SessionStorage session) : super(ApiClient(session));

  @override
  Future<List<Order>> fetchOrders() async => [];

  @override
  Future<Map<String, dynamic>> fetchDashboardStats({String? period}) async =>
      {};

  @override
  Future<Map<String, dynamic>> fetchDashboardSales() async => {};
}

class _FakePaymentService extends PaymentService {
  _FakePaymentService(SessionStorage session) : super(ApiClient(session));

  @override
  Future<List<PendingPayment>> fetchPendingPayments() async => [];
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('register closes auth route and opens customer home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final session = SessionStorage();
    await session.load();
    final auth = AuthProvider(_FakeAuthService(session));
    await auth.restoreSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<MenuService>.value(value: _FakeMenuService(session)),
          ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
          Provider<OrderService>.value(value: _FakeOrderService(session)),
          Provider<PaymentService>.value(value: _FakePaymentService(session)),
          Provider<TableService>.value(value: TableService(ApiClient(session))),
        ],
        child: const MaterialApp(home: AuthGate()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Customer Baru');
    await tester.enterText(fields.at(1), 'baru@example.com');
    await tester.enterText(fields.at(2), 'rahasia123');
    await tester.enterText(fields.at(3), 'rahasia123');

    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.byType(CustomerHomeScreen), findsOneWidget);
    expect(find.textContaining('Customer.'), findsOneWidget);
  });

  testWidgets('admin login opens admin shell', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final session = SessionStorage();
    await session.load();
    final auth = AuthProvider(_FakeAuthService(session, role: 'admin'));
    await auth.restoreSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<MenuService>.value(value: _FakeMenuService(session)),
          ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
          Provider<OrderService>.value(value: _FakeOrderService(session)),
          Provider<PaymentService>.value(value: _FakePaymentService(session)),
          Provider<TableService>.value(value: TableService(ApiClient(session))),
        ],
        child: const MaterialApp(home: AuthGate()),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin@example.com');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminShell), findsOneWidget);
    expect(find.byType(CustomerShell), findsNothing);
    expect(find.text('Halo, Admin.'), findsOneWidget);
  });

  testWidgets('auth layout shows the coffee photo on mobile and desktop', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthScaffold(
          title: 'Selamat datang\nkembali.',
          subtitle: 'Masuk untuk lanjut memesan kopi favorit kamu.',
          child: const SizedBox(height: 160),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final coffeePhoto = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/images/coffee_beans.png',
    );
    expect(coffeePhoto, findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();

    expect(coffeePhoto, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('primary button scales while pressed and springs back', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: PrimaryButton(label: 'Coba animasi', onPressed: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scaleFinder = find.descendant(
      of: find.byType(PressableScale),
      matching: find.byType(AnimatedScale),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Coba animasi')),
    );
    await tester.pump();

    expect(tester.widget<AnimatedScale>(scaleFinder).scale, lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);
  });
}
