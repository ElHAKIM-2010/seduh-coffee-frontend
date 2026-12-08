import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/models/menu.dart';
import 'package:frontendseduhcoffe/models/user.dart';
import 'package:frontendseduhcoffe/providers/auth_provider.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_home_screen.dart';
import 'package:frontendseduhcoffe/screens/admin/admin_menu_form_screen.dart';
import 'package:frontendseduhcoffe/screens/menu_detail_screen.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/auth_service.dart';
import 'package:frontendseduhcoffe/services/menu_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:frontendseduhcoffe/widgets/primary_button.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService(SessionStorage session)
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
    return const AppUser(
      id: 9,
      name: 'Admin Seduh',
      email: 'admin@example.com',
      role: 'admin',
    );
  }
}

class _FakeMenuService extends MenuService {
  final List<MenuItem> menus;

  _FakeMenuService(this.menus, SessionStorage session)
    : super(ApiClient(session));

  @override
  Future<List<MenuItem>> fetchMenus() async => List<MenuItem>.of(menus);

  @override
  Future<int> createMenu({
    required String name,
    String? description,
    required double price,
    String? imageUrl,
    required String category,
    bool isAvailable = true,
  }) async {
    final menu = MenuItem(
      id: 99,
      name: name,
      description: description,
      price: price,
      imageUrl: imageUrl,
      category: category,
      isAvailable: isAvailable,
      createdAt: null,
    );
    menus.add(menu);
    return menu.id;
  }

  @override
  Future<void> updateMenu(
    int id, {
    required String name,
    String? description,
    required double price,
    String? imageUrl,
    required String category,
    required bool isAvailable,
  }) async {
    final index = menus.indexWhere((menu) => menu.id == id);
    menus[index] = MenuItem(
      id: id,
      name: name,
      description: description,
      price: price,
      imageUrl: imageUrl,
      category: category,
      isAvailable: isAvailable,
      createdAt: menus[index].createdAt,
    );
  }

  @override
  Future<void> deleteMenu(int id) async {
    menus.removeWhere((menu) => menu.id == id);
  }
}

MenuItem _menu({
  required int id,
  required String name,
  required double price,
  required String category,
  bool isAvailable = true,
}) {
  return MenuItem(
    id: id,
    name: name,
    description: 'Deskripsi $name',
    price: price,
    imageUrl: null,
    category: category,
    isAvailable: isAvailable,
    createdAt: null,
  );
}

Future<_FakeMenuService> _pumpAdminHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final session = SessionStorage();
  await session.load();
  final auth = AuthProvider(_FakeAuthService(session));
  await auth.login('admin@example.com', 'rahasia123');
  final menuService = _FakeMenuService([
    _menu(id: 1, name: 'Americano', price: 15000, category: 'Coffee'),
    _menu(id: 2, name: 'Matcha Latte', price: 22000, category: 'Non Coffee'),
  ], session);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        Provider<MenuService>.value(value: menuService),
      ],
      child: const MaterialApp(home: AdminHomeScreen()),
    ),
  );
  await tester.pumpAndSettle();

  return menuService;
}

void main() {
  testWidgets('admin can open details and edit from there', (tester) async {
    final menuService = await _pumpAdminHome(tester);

    await tester.tap(find.text('Americano'));
    await tester.pumpAndSettle();

    expect(find.byType(MenuDetailScreen), findsOneWidget);
    expect(find.text('Detail menu'), findsOneWidget);
    expect(find.text('Deskripsi Americano'), findsOneWidget);

    await tester.ensureVisible(find.text('Edit menu'));
    await tester.tap(find.text('Edit menu'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminMenuFormScreen), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), '18000');
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(find.byType(MenuDetailScreen), findsNothing);
    expect(find.byType(AdminHomeScreen), findsOneWidget);
    expect(menuService.menus.first.price, 18000);
  });

  testWidgets('coffee menu uses the local photo when URL is empty', (
    tester,
  ) async {
    await _pumpAdminHome(tester);

    final localPhoto = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/images/coffee_beans.png',
    );
    expect(localPhoto, findsWidgets);

    await tester.tap(find.text('Americano'));
    await tester.pumpAndSettle();

    expect(localPhoto, findsWidgets);
  });

  testWidgets('admin sees guidance when photo URL is not a direct image', (
    tester,
  ) async {
    await _pumpAdminHome(tester);
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(
      fields.at(4),
      'https://example.com/blog/artikel-kopi',
    );
    await tester.pumpAndSettle();

    expect(find.text('Foto belum bisa dimuat'), findsOneWidget);
    expect(find.textContaining('Klik kanan foto'), findsOneWidget);
  });

  testWidgets('admin can create a menu', (tester) async {
    final menuService = await _pumpAdminHome(tester);

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Kopi Baru');
    await tester.enterText(fields.at(1), 'Coffee');
    await tester.enterText(fields.at(2), '16000');
    await tester.enterText(fields.at(3), 'Kopi racikan baru');
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Baru'), findsOneWidget);
    expect(menuService.menus.any((menu) => menu.name == 'Kopi Baru'), isTrue);
  });

  testWidgets('admin can edit a menu and mark it unavailable', (tester) async {
    final menuService = await _pumpAdminHome(tester);

    await tester.ensureVisible(find.byTooltip('Edit Americano'));
    await tester.tap(find.byTooltip('Edit Americano'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Americano Premium');
    await tester.enterText(fields.at(2), '17000');
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text('Americano Premium'), findsOneWidget);
    expect(find.text('Habis'), findsOneWidget);
    expect(menuService.menus.first.price, 17000);
    expect(menuService.menus.first.isAvailable, isFalse);
  });

  testWidgets('admin can delete a menu after confirmation', (tester) async {
    final menuService = await _pumpAdminHome(tester);

    await tester.ensureVisible(find.byTooltip('Hapus Americano'));
    await tester.tap(find.byTooltip('Hapus Americano'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus menu ini?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Americano'), findsNothing);
    expect(menuService.menus.any((menu) => menu.id == 1), isFalse);
  });
}
