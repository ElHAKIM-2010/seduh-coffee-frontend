import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, restoring, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AppUser? _user;
  AuthStatus _status = AuthStatus.initial;
  bool _isBusy = false;
  String? _errorMessage;

  AuthProvider(this._authService);

  AppUser? get user => _user;
  AuthStatus get status => _status;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  bool get isAdmin => _user?.role == 'admin';

  Future<void> restoreSession() async {
    if (_status != AuthStatus.initial) return;

    _status = AuthStatus.restoring;
    notifyListeners();

    if (!_authService.hasSession) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      _user = await _authService.getCurrentUser();
      _status = AuthStatus.authenticated;
    } on ApiException catch (error) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;

      if (error.isUnauthorized) {
        await _authService.logout();
      }
    } on FormatException {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Sesi tersimpan tidak valid. Silakan login kembali.';
      await _authService.logout();
    }

    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    return _authenticate(() => _authService.login(email, password));
  }

  Future<bool> register(String name, String email, String password) async {
    return _authenticate(() => _authService.register(name, email, password));
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> expireSession() async {
    await _authService.logout();
    _user = null;
    _errorMessage = 'Sesi kamu sudah berakhir. Silakan masuk kembali.';
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _authenticate(Future<AppUser> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await action();
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (error) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;
      return false;
    } on FormatException {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Data akun dari server tidak dapat dibaca';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
