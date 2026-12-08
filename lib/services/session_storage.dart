import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

class SessionStorage {
  static const _tokenKey = 'seduh_auth_token';
  static const _userKey = 'seduh_user';

  SharedPreferences? _preferences;
  String? _token;
  AppUser? _user;

  String? get token => _token;
  AppUser? get user => _user;

  Future<void> load() async {
    _preferences = await SharedPreferences.getInstance();
    _token = _preferences?.getString(_tokenKey);

    final rawUser = _preferences?.getString(_userKey);
    if (rawUser == null) return;

    try {
      final decoded = jsonDecode(rawUser);
      if (decoded is Map<String, dynamic>) {
        _user = AppUser.fromJson(decoded);
      }
    } on FormatException {
      await _preferences?.remove(_userKey);
    }
  }

  Future<void> saveToken(String token) async {
    _token = token;
    await _preferences?.setString(_tokenKey, token);
  }

  Future<void> saveUser(AppUser user) async {
    _user = user;
    await _preferences?.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> clear() async {
    _token = null;
    _user = null;
    await _preferences?.remove(_tokenKey);
    await _preferences?.remove(_userKey);
  }
}
