import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

class HttpClient {
  static final HttpClient _instance = HttpClient._();
  factory HttpClient() => _instance;
  HttpClient._();

  final _storage = const FlutterSecureStorage();
  bool _isRefreshing = false;

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> getWithQuery(String path, {Map<String, String>? query}) {
    final uri = Uri(path: path, queryParameters: query);
    final target = uri.query.isEmpty ? path : '$path?${uri.query}';
    return _request('GET', target);
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _request('POST', path, body: body);
  Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _request('PUT', path, body: body);
  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _request('PATCH', path, body: body);
  Future<dynamic> delete(String path) => _request('DELETE', path);

  Future<void> saveTokens(String access, {String? refresh}) async {
    await _storage.write(key: _accessKey, value: access);
    if (refresh != null) await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  Future<bool> hasToken() async =>
      (await _storage.read(key: _accessKey)) != null;
  Future<String?> getAccessToken() => _storage.read(key: _accessKey);

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool retry = true,
  }) async {
    final token = await _storage.read(key: _accessKey);
    final response = await _send(method, path, body: body, token: token);

    if (response.statusCode == 401 && retry && !_isRefreshing) {
      final decoded = _tryDecode(response.body);
      if (decoded?['code'] == 'TOKEN_EXPIRED') {
        final refreshed = await _doRefresh();
        if (refreshed) return _request(method, path, body: body, retry: false);
      }
      throw ApiException.fromStatus(401, _message(response));
    }

    return _handleResponse(response);
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final encoded = body != null ? jsonEncode(body) : null;

    try {
      return await (switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: encoded),
        'PUT' => http.put(uri, headers: headers, body: encoded),
        'PATCH' => http.patch(uri, headers: headers, body: encoded),
        'DELETE' => http.delete(uri, headers: headers),
        _ => throw ArgumentError('Unknown method: $method'),
      }).timeout(ApiConfig.receiveTimeout);
    } on SocketException {
      throw ApiException.network('No internet connection');
    } on Exception catch (e) {
      throw ApiException.network(e.toString());
    }
  }

  Future<bool> _doRefresh() async {
    _isRefreshing = true;
    try {
      final refreshToken = await _storage.read(key: _refreshKey);
      if (refreshToken == null) return false;
      final res = await _send(
        'POST',
        '${ApiConfig.auth}/refresh',
        body: {'refreshToken': refreshToken},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        await saveTokens(
          data['accessToken'] as String,
          refresh: data['refreshToken'] as String?,
        );
        return true;
      }
      await clearTokens();
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  dynamic _handleResponse(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return _tryDecode(res.body);
    }
    final body = _tryDecode(res.body);
    final message = body?['error'] as String? ?? 'Request failed';
    final errors = body?['errors'] as List<dynamic>?;
    throw ApiException.fromStatus(res.statusCode, message, errors: errors);
  }

  dynamic _tryDecode(String body) {
    try {
      return body.isNotEmpty ? jsonDecode(body) : null;
    } catch (_) {
      return null;
    }
  }

  String _message(http.Response res) {
    final body = _tryDecode(res.body);
    return body?['error'] as String? ?? 'Unauthorised';
  }
}
