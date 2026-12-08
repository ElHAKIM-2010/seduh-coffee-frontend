import '../models/order.dart';
import 'api_client.dart';
import 'api_exception.dart';

class OrdersPage {
  final List<Order> orders;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasMore;

  const OrdersPage({
    required this.orders,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.hasMore,
  });
}

class OrderService {
  final ApiClient _api;

  OrderService(this._api);

  Future<OrdersPage> fetchOrdersPage({
    int page = 1,
    int limit = 20,
    OrderStatus? orderStatus,
  }) async {
    final query = Uri(
      queryParameters: <String, String>{
        'page': '$page',
        'limit': '$limit',
        if (orderStatus != null) 'order_status': orderStatus.wire,
      },
    ).query;
    final response = await _api.get('/api/orders?$query');
    final data = response['data'];

    if (data is! List) {
      throw const ApiException('Daftar pesanan tidak dapat dibaca');
    }

    final meta = response['meta'];
    final orders = data
        .whereType<Map>()
        .map((item) => Order.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    int readInt(String key, int fallback) {
      if (meta is Map) {
        final value = int.tryParse(meta[key]?.toString() ?? '');
        if (value != null) return value;
      }
      return fallback;
    }

    return OrdersPage(
      orders: orders,
      page: readInt('page', page),
      limit: readInt('limit', limit),
      total: readInt('total', orders.length),
      totalPages: readInt('total_pages', 1),
      hasMore: meta is Map && meta['has_more'] == true,
    );
  }

  /// Dipakai dashboard yang butuh daftar terbaru dalam jumlah banyak.
  Future<List<Order>> fetchOrders() async {
    final result = await fetchOrdersPage(limit: 100);
    return result.orders;
  }

  Future<Order> fetchOrder(int id) async {
    final response = await _api.get('/api/orders/$id');
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Detail pesanan tidak dapat dibaca');
    }

    return Order.fromJson(data);
  }

  Future<Order> createOrder({
    required OrderType orderType,
    String? tableNumber,
    String? recipientName,
    String? recipientPhone,
    String? deliveryAddress,
    required PaymentMethod paymentMethod,
    String? notes,
    required List<OrderInputItem> items,
    String? idempotencyKey,
  }) async {
    final response = await _api.post(
      '/api/orders',
      headers: idempotencyKey == null
          ? null
          : {'Idempotency-Key': idempotencyKey},
      body: {
        'order_type': orderType.wire,
        'table_number': tableNumber?.trim(),
        'recipient_name': recipientName?.trim(),
        'recipient_phone': recipientPhone?.trim(),
        'delivery_address': deliveryAddress?.trim(),
        'payment_method': paymentMethod.wire,
        'notes': notes?.trim(),
        'items': items.map((item) => item.toJson()).toList(),
      },
    );
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Pesanan baru tidak dapat dibaca');
    }

    return Order.fromJson(data);
  }

  Future<void> updateOrderStatus(int id, OrderStatus status) async {
    await _api.patch(
      '/api/orders/$id/status',
      body: {'order_status': status.wire},
    );
  }

  Future<void> updatePaymentStatus(int id, PaymentStatus status) async {
    await _api.patch(
      '/api/orders/$id/payment-status',
      body: {'payment_status': status.wire},
    );
  }

  Future<Map<String, dynamic>> fetchDashboardStats({String? period}) async {
    final query = Uri(
      queryParameters: period == null ? {} : <String, String>{'period': period},
    ).query;
    final response = await _api.get('/api/dashboard/stats?$query');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Statistik dashboard tidak dapat dibaca');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> fetchDashboardSales() async {
    final response = await _api.get('/api/dashboard/sales');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data penjualan tidak dapat dibaca');
    }
    return Map<String, dynamic>.from(data);
  }
}
