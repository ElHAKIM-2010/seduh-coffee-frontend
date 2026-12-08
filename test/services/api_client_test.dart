import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/api_exception.dart';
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

  test('sends bearer token and parses successful response', () async {
    await session.saveToken('token-uji');
    late http.Request capturedRequest;

    final api = ApiClient(
      session,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {'id': 1, 'name': 'Kopi Seduh'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await api.get('/api/menus');

    expect(capturedRequest.method, 'GET');
    expect(capturedRequest.url.path, '/api/menus');
    expect(capturedRequest.headers['Authorization'], 'Bearer token-uji');
    expect(response['success'], isTrue);
  });

  test('encodes JSON body for login request', () async {
    late http.Request capturedRequest;

    final api = ApiClient(
      session,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({'success': true}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await api.post(
      '/api/auth/login',
      body: {'email': 'hakim@example.com', 'password': 'rahasia123'},
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.headers['Content-Type'], 'application/json');
    expect(jsonDecode(capturedRequest.body), {
      'email': 'hakim@example.com',
      'password': 'rahasia123',
    });
  });

  test('uses backend error message for failed request', () async {
    final api = ApiClient(
      session,
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'success': false,
            'message': 'Email atau password salah',
          }),
          401,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    await expectLater(
      api.post(
        '/api/auth/login',
        body: {'email': 'salah@example.com', 'password': 'salah123'},
      ),
      throwsA(
        isA<ApiException>()
            .having(
              (error) => error.message,
              'message',
              'Email atau password salah',
            )
            .having((error) => error.statusCode, 'statusCode', 401)
            .having((error) => error.isUnauthorized, 'isUnauthorized', isTrue),
      ),
    );
  });
}
