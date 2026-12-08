import '../models/table.dart';
import 'api_client.dart';
import 'api_exception.dart';

class TableService {
  final ApiClient _api;

  TableService(this._api);

  Future<List<AppTable>> fetchTables({bool availableOnly = false}) async {
    final query = Uri(
      queryParameters: availableOnly ? { 'available': 'true' } : {},
    ).query;
    final response = await _api.get('/api/tables?$query');
    final data = response['data'];

    if (data is! List) {
      throw const ApiException('Daftar meja tidak dapat dibaca');
    }

    return data
        .whereType<Map>()
        .map((item) => AppTable.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<AppTable> fetchTable(int id) async {
    final response = await _api.get('/api/tables/$id');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Detail meja tidak dapat dibaca');
    }
    return AppTable.fromJson(data);
  }

  Future<int> createTable({
    required String number,
    required int capacity,
    required String status,
  }) async {
    final response = await _api.post(
      '/api/tables',
      body: { 'number': number.trim(), 'capacity': capacity, 'status': status },
    );
    final id = int.tryParse(response['id']?.toString() ?? '');
    if (id == null) {
      throw const ApiException('ID meja baru tidak diterima dari server');
    }
    return id;
  }

  Future<void> updateTable({
    required int id,
    required String number,
    required int capacity,
    required String status,
  }) async {
    await _api.put(
      '/api/tables/$id',
      body: { 'number': number.trim(), 'capacity': capacity, 'status': status },
    );
  }

  Future<void> deleteTable(int id) async {
    await _api.delete('/api/tables/$id');
  }
}
