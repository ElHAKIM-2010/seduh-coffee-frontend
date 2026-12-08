import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/menu_service.dart';
import 'services/order_service.dart';
import 'services/payment_service.dart';
import 'services/session_storage.dart';
import 'services/table_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final session = SessionStorage();
  await session.load();

  late final AuthProvider authProvider;
  final apiClient = ApiClient(
    session,
    onUnauthorized: () {
      authProvider.expireSession();
    },
  );
  authProvider = AuthProvider(AuthService(apiClient, session))
    ..restoreSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        Provider<ApiClient>.value(value: apiClient),
        Provider<MenuService>(create: (_) => MenuService(apiClient)),
        Provider<OrderService>(create: (_) => OrderService(apiClient)),
        Provider<PaymentService>(create: (_) => PaymentService(apiClient)),
        Provider<TableService>(create: (_) => TableService(apiClient)),
      ],
      child: const SeduhCoffeeApp(),
    ),
  );
}
