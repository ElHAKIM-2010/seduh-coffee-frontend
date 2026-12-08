import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/menu_service.dart';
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

  test('creates menu and returns inserted id', () async {
    late http.Request capturedRequest;
    final service = MenuService(
      ApiClient(
        session,
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'success': true, 'id': 12}),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final id = await service.createMenu(
      name: '  Kopi Seduh  ',
      description: '  Kopi gula aren  ',
      price: 18000,
      imageUrl: '  ',
      category: ' Coffee ',
      isAvailable: true,
    );

    expect(id, 12);
    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/menus');
    expect(jsonDecode(capturedRequest.body), {
      'name': 'Kopi Seduh',
      'description': 'Kopi gula aren',
      'price': 18000,
      'image_url': null,
      'category': 'Coffee',
      'is_available': true,
    });
  });

  test('updates menu through PUT endpoint', () async {
    late http.Request capturedRequest;
    final service = MenuService(
      ApiClient(
        session,
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'success': true}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await service.updateMenu(
      12,
      name: 'Matcha Latte',
      description: null,
      price: 22000,
      imageUrl: 'https://example.com/matcha.jpg',
      category: 'Non Coffee',
      isAvailable: false,
    );

    expect(capturedRequest.method, 'PUT');
    expect(capturedRequest.url.path, '/api/menus/12');
    expect(jsonDecode(capturedRequest.body), {
      'name': 'Matcha Latte',
      'description': null,
      'price': 22000,
      'image_url': 'https://example.com/matcha.jpg',
      'category': 'Non Coffee',
      'is_available': false,
    });
  });

  test('deletes menu through DELETE endpoint', () async {
    late http.Request capturedRequest;
    final service = MenuService(
      ApiClient(
        session,
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'success': true}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await service.deleteMenu(12);

    expect(capturedRequest.method, 'DELETE');
    expect(capturedRequest.url.path, '/api/menus/12');
    expect(capturedRequest.body, isEmpty);
  });
}
