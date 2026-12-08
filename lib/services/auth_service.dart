import '../models/user.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'session_storage.dart';

class AuthService {
  final ApiClient _api;
  final SessionStorage _session;

  AuthService(this._api, this._session);

  bool get hasSession => _session.token?.isNotEmpty ?? false;

  Future<AppUser> login(String email, String password) {
    return _authenticate('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  Future<AppUser> register(String name, String email, String password) {
    return _authenticate('/api/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });
  }

  Future<AppUser> getCurrentUser() async {
    final response = await _api.get('/api/auth/me');
    final data = response['data'];

    if (data is! Map<String, dynamic> ||
        data['user'] is! Map<String, dynamic>) {
      throw const ApiException('Data pengguna tidak ditemukan');
    }

    final verifiedUser = Map<String, dynamic>.from(data['user'] as Map);
    final rawId = verifiedUser['userId'] ?? verifiedUser['id'];
    final role = verifiedUser['role'];

    if (rawId == null || (role != 'admin' && role != 'customer')) {
      throw const FormatException('Data verifikasi pengguna tidak lengkap');
    }

    final id = int.parse(rawId.toString());
    final cachedUser = _session.user;
    final rawName = verifiedUser['name'];
    final rawEmail = verifiedUser['email'];

    final name = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : (cachedUser?.id == id ? cachedUser!.name : 'Pengguna Seduh');
    final email = rawEmail is String
        ? rawEmail.trim()
        : (cachedUser?.id == id ? cachedUser!.email : '');

    final user = AppUser(
      id: id,
      name: name,
      email: email,
      role: role.toString(),
    );

    await _session.saveUser(user);
    return user;
  }

  Future<void> logout() => _session.clear();

  Future<AppUser> _authenticate(String path, Map<String, dynamic> body) async {
    final response = await _api.post(path, body: body);
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data autentikasi tidak ditemukan');
    }

    final token = data['token'];
    final user = data['user'];

    if (token is! String || token.isEmpty || user is! Map<String, dynamic>) {
      throw const ApiException('Autentikasi server tidak lengkap');
    }

    await _session.saveToken(token);
    final authenticatedUser = AppUser.fromJson(Map<String, dynamic>.from(user));
    await _session.saveUser(authenticatedUser);
    return authenticatedUser;
  }
}
