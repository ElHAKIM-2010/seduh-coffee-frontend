import '../models/order.dart';
import 'api_client.dart';
import 'api_exception.dart';

class PaymentService {
  final ApiClient _api;

  PaymentService(this._api);

  Future<void> submitProof({
    required int orderId,
    required String proofUrl,
  }) async {
    await _api.post(
      '/api/payments/proof',
      body: {'order_id': orderId, 'payment_proof_url': proofUrl.trim()},
    );
  }

  Future<List<PendingPayment>> fetchPendingPayments() async {
    final response = await _api.get('/api/payments/pending');
    final data = response['data'];

    if (data is! List) {
      throw const ApiException('Daftar pembayaran tidak dapat dibaca');
    }

    return data
        .whereType<Map>()
        .map((item) => PendingPayment.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<PaymentHistoryEntry>> fetchPaymentHistory({
    PaymentStatus? status,
    int limit = 50,
  }) async {
    final query = Uri(
      queryParameters: <String, String>{
        'limit': '$limit',
        if (status == PaymentStatus.paid || status == PaymentStatus.rejected)
          'status': status!.wire,
      },
    ).query;
    final response = await _api.get('/api/payments/history?$query');
    final data = response['data'];

    if (data is! List) {
      throw const ApiException('Riwayat pembayaran tidak dapat dibaca');
    }

    return data
        .whereType<Map>()
        .map(
          (item) => PaymentHistoryEntry.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }
}
