import '../models/menu.dart';
import 'api_client.dart';
import 'api_exception.dart';

class MenuService {
  final ApiClient _api;

  MenuService(this._api);

  Future<List<MenuItem>> fetchMenus() async {
    final response = await _api.get('/api/menus');
    final data = response['data'];

    if (data is! List) {
      throw const ApiException('Daftar menu tidak dapat dibaca');
    }

    return data
        .whereType<Map>()
        .map((item) => MenuItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<MenuItem> fetchMenuById(int id) async {
    final response = await _api.get('/api/menus/$id');
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Detail menu tidak dapat dibaca');
    }

    return MenuItem.fromJson(data);
  }

  Future<int> createMenu({
    required String name,
    String? description,
    required double price,
    String? imageUrl,
    required String category,
    bool isAvailable = true,
  }) async {
    final response = await _api.post(
      '/api/menus',
      body: _menuPayload(
        name: name,
        description: description,
        price: price,
        imageUrl: imageUrl,
        category: category,
        isAvailable: isAvailable,
      ),
    );
    final id = int.tryParse(response['id']?.toString() ?? '');

    if (id == null) {
      throw const ApiException('ID menu baru tidak diterima dari server');
    }

    return id;
  }

  Future<void> updateMenu(
    int id, {
    required String name,
    String? description,
    required double price,
    String? imageUrl,
    required String category,
    required bool isAvailable,
  }) async {
    await _api.put(
      '/api/menus/$id',
      body: _menuPayload(
        name: name,
        description: description,
        price: price,
        imageUrl: imageUrl,
        category: category,
        isAvailable: isAvailable,
      ),
    );
  }

  Future<void> deleteMenu(int id) async {
    await _api.delete('/api/menus/$id');
  }

  Map<String, dynamic> _menuPayload({
    required String name,
    String? description,
    required double price,
    String? imageUrl,
    required String category,
    required bool isAvailable,
  }) {
    final cleanDescription = description?.trim();
    final cleanImageUrl = imageUrl?.trim();

    return {
      'name': name.trim(),
      'description': cleanDescription == null || cleanDescription.isEmpty
          ? null
          : cleanDescription,
      'price': price,
      'image_url': cleanImageUrl == null || cleanImageUrl.isEmpty
          ? null
          : cleanImageUrl,
      'category': category.trim(),
      'is_available': isAvailable,
    };
  }
}
