import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user_model.dart';
import '../config/api_config.dart';
import '../services/http_client.dart';
import '../services/user_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider();

  static const _legacyUserKey = 'auth_user';

  final HttpClient _client = HttpClient();
  final UserService _userService = UserService();

  String? _token;
  UserProfile? _user;
  bool _loading = false;

  String? get token => _token;
  UserProfile? get user => _user;
  bool get isAuthenticated => _token != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isLoading => _loading;

  void setUser(UserProfile user) {
    _user = user;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    try {
      _user = await _userService.getProfile();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> tryRestoreSession() async {
    _loading = true;
    notifyListeners();
    try {
      _token = await _client.getAccessToken();
      if (_token != null) {
        _user = await _userService.getProfile();
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _loading = true;
    notifyListeners();
    try {
      final res =
          await _client.post(
                '${ApiConfig.auth}/login',
                body: {'email': email.trim().toLowerCase(), 'password': password},
              )
              as Map<String, dynamic>;

      final token = (res['token'] ?? '').toString();
      if (token.isEmpty) return false;

      await _client.saveTokens(token);
      _token = token;

      try {
        _user = await _userService.getProfile();
      } catch (_) {
        final rawUser = res['user'] as Map<String, dynamic>? ?? const {};
        _user = UserProfile(
          id: (rawUser['id'] ?? '').toString(),
          name: (rawUser['name'] ?? '').toString(),
          email: (rawUser['email'] ?? '').toString(),
          isAdmin: (rawUser['role'] ?? '').toString() == 'admin',
        );
      }

      return true;
    } catch (_) {
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      final res =
          await _client.post(
                '${ApiConfig.auth}/register',
                body: {
                  'name': name.trim(),
                  'email': email.trim().toLowerCase(),
                  'password': password,
                },
              )
              as Map<String, dynamic>;

      final token = (res['token'] ?? '').toString();
      if (token.isEmpty) return false;

      await _client.saveTokens(token);
      _token = token;
      _user = await _userService.getProfile();

      return true;
    } catch (_) {
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    await _client.clearTokens();
    const storage = FlutterSecureStorage();
    await storage.delete(key: _legacyUserKey);
    notifyListeners();
  }
}
