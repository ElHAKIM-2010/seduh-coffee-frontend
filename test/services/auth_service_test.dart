import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/services/api_client.dart';
import 'package:frontendseduhcoffe/services/auth_service.dart';
import 'package:frontendseduhcoffe/services/session_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'stores session and restores profile through verification endpoint',
    () async {
      SharedPreferences.setMockInitialValues({});
      final session = SessionStorage();
      await session.load();

      final api = ApiClient(
        session,
        client: MockClient((request) async {
          final isVerification = request.url.path == '/api/auth/me';
          final data = isVerification
              ? {
                  'user': {'userId': 7, 'role': 'customer'},
                }
              : {
                  'token': 'jwt-dari-backend',
                  'user': {
                    'id': 7,
                    'name': 'Hakim Seduh',
                    'email': 'hakim@example.com',
                    'role': 'customer',
                  },
                };

          return http.Response(
            jsonEncode({'success': true, 'data': data}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final authService = AuthService(api, session);
      final user = await authService.login('hakim@example.com', 'rahasia123');

      expect(user.id, 7);
      expect(user.firstName, 'Hakim');
      expect(user.role, 'customer');
      expect(session.token, 'jwt-dari-backend');
      expect(session.user?.name, 'Hakim Seduh');
      expect(authService.hasSession, isTrue);

      final restoredSession = SessionStorage();
      await restoredSession.load();
      final restoredApi = ApiClient(
        restoredSession,
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'user': {'userId': 7, 'role': 'customer'},
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );

      final restoredUser = await AuthService(
        restoredApi,
        restoredSession,
      ).getCurrentUser();

      expect(restoredSession.token, 'jwt-dari-backend');
      expect(restoredUser.id, 7);
      expect(restoredUser.name, 'Hakim Seduh');
      expect(restoredUser.email, 'hakim@example.com');
      expect(restoredUser.role, 'customer');
    },
  );
}
