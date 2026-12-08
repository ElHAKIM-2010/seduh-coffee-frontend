import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/models/menu.dart';
import 'package:frontendseduhcoffe/providers/auth_provider.dart';
import 'package:frontendseduhcoffe/screens/customer/customer_home_screen.dart';
import 'package:frontendseduhcoffe/screens/menu_detail_screen.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/auth_service.dart';
import 'package:frontendseduhcoffe/services/menu_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:frontendseduhcoffe/widgets/menu_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMenuService extends MenuService {
  final List<MenuItem> menus;

  _FakeMenuService(this.menus) : super(ApiClient(SessionStorage()));

  @override
  Future<List<MenuItem>> fetchMenus() async => menus;
}

void main() {
  testWidgets('customer can open menu details', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final session = SessionStorage();
    await session.load();
    final menus = [
      MenuItem(
        id: 1,
        name: 'Americano',
        description: 'Kopi hitam klasik',
        price: 15000,
        imageUrl: null,
        category: 'Coffee',
        isAvailable: true,
        createdAt: null,
      ),
    ];

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) =>
                AuthProvider(AuthService(ApiClient(session), session)),
          ),
          Provider<MenuService>.value(value: _FakeMenuService(menus)),
        ],
        child: const MaterialApp(home: CustomerHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(MenuCard, 'Americano'));
    await tester.pumpAndSettle();

    expect(find.byType(MenuDetailScreen), findsOneWidget);
    expect(find.text('Detail menu'), findsOneWidget);
    expect(find.text('Kopi hitam klasik'), findsOneWidget);
    expect(find.text('Menu ini tersedia untuk dipesan.'), findsOneWidget);
    expect(find.text('Edit menu'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(CustomerHomeScreen), findsOneWidget);
  });

  testWidgets('filters real menu list by search query', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final session = SessionStorage();
    await session.load();

    final menus = [
      MenuItem(
        id: 1,
        name: 'Americano',
        description: 'Kopi hitam klasik',
        price: 15000,
        imageUrl: null,
        category: 'Coffee',
        isAvailable: true,
        createdAt: null,
      ),
      MenuItem(
        id: 2,
        name: 'Matcha Latte',
        description: 'Matcha creamy',
        price: 22000,
        imageUrl: null,
        category: 'Non Coffee',
        isAvailable: true,
        createdAt: null,
      ),
    ];

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) =>
                AuthProvider(AuthService(ApiClient(session), session)),
          ),
          Provider<MenuService>.value(value: _FakeMenuService(menus)),
        ],
        child: const MaterialApp(home: CustomerHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(MenuCard, 'Americano'), findsOneWidget);
    expect(find.widgetWithText(MenuCard, 'Matcha Latte'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Americano');
    await tester.pumpAndSettle();

    expect(find.widgetWithText(MenuCard, 'Americano'), findsOneWidget);
    expect(find.widgetWithText(MenuCard, 'Matcha Latte'), findsNothing);
    expect(find.text('1 menu'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tidak ada');
    await tester.pumpAndSettle();

    expect(find.text('Gak ketemu'), findsOneWidget);

    await tester.ensureVisible(find.text('Reset filter'));
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(MenuCard, 'Americano'), findsOneWidget);
    expect(find.widgetWithText(MenuCard, 'Matcha Latte'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Non Coffee'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(MenuCard, 'Matcha Latte'), findsOneWidget);
    expect(find.widgetWithText(MenuCard, 'Americano'), findsNothing);
    expect(find.text('1 menu'), findsOneWidget);
  });
}
