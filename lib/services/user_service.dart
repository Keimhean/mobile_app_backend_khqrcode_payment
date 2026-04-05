import 'dart:convert';

import '../config/api_config.dart';
import '../models/models.dart';
import '../models/user_model.dart';
import '../models/user_notification.dart';
import 'package:http/http.dart' as http;
import 'http_client.dart';

class UserService {
  static final UserService _instance = UserService._();
  factory UserService() => _instance;
  UserService._();

  final HttpClient _client = HttpClient();

  UserProfile? _cachedProfile;
  Map<String, dynamic> _settings = const {};

  String get storeName => (_settings['store_name'] ?? 'KH Store').toString();

  Future<UserProfile> getProfile() async {
    final data =
        await _client.get('${ApiConfig.users}/me/profile')
            as Map<String, dynamic>;
    _settings = data['settings'] as Map<String, dynamic>? ?? const {};
    final profileRaw =
        data['profile'] as Map<String, dynamic>? ??
        data;
    _cachedProfile = UserProfile.fromJson(profileRaw);
    return _cachedProfile!;
  }

  Future<UserProfile> updateProfile({
    required String name,
    required String phone,
    String? photoUrl,
  }) async {
    final data =
        await _client.put(
              '${ApiConfig.users}/me/profile',
              body: {
                'name': name,
                'phone': phone,
                'photoUrl': photoUrl ?? '',
              },
            )
            as Map<String, dynamic>;
    final raw = data['profile'] as Map<String, dynamic>? ?? data;
    _cachedProfile = UserProfile.fromJson(raw);
    return _cachedProfile!;
  }

  Future<String> uploadProfilePhoto(String filePath) async {
    final token = await _client.getAccessToken();
    if (token == null || token.isEmpty) {
      throw Exception('Not authenticated');
    }

    final req = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.users}/me/profile/photo'),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('photo', filePath));

    final res = await req.send().timeout(ApiConfig.receiveTimeout);
    final body = await res.stream.bytesToString();
    final decoded = body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(body) as Map<String, dynamic>;

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception((decoded['message'] ?? 'Photo upload failed').toString());
    }

    return (decoded['photoUrl'] ?? '').toString();
  }

  Future<void> changePassword({
    required String current,
    required String newPass,
  }) async {
    throw UnimplementedError('changePassword endpoint is not implemented yet');
  }

  Future<List<Address>> getAddresses() async {
    final data =
        await _client.get('${ApiConfig.users}/me/addresses')
            as Map<String, dynamic>;
    final items = (data['addresses'] as List<dynamic>? ?? const [])
        .map((e) => Address.fromJson(e as Map<String, dynamic>))
        .toList();
    if (_cachedProfile != null) {
      _cachedProfile = UserProfile(
        id: _cachedProfile!.id,
        name: _cachedProfile!.name,
        email: _cachedProfile!.email,
        isAdmin: _cachedProfile!.isAdmin,
        photoUrl: _cachedProfile!.photoUrl,
        phone: _cachedProfile!.phone,
        addresses: items,
      );
    }
    return items;
  }

  Future<List<Address>> addAddress(Address address) async {
    await _client.post(
      '${ApiConfig.users}/me/addresses',
      body: {
        'label': address.label,
        'receiver': address.receiver,
        'phone': address.phone,
        'fullAddress': address.fullAddress,
        'isDefault': address.isDefault,
      },
    );
    return getAddresses();
  }

  Future<List<Address>> updateAddress(Address address) async {
    await _client.put(
      '${ApiConfig.users}/me/addresses/${address.id}',
      body: {
        'label': address.label,
        'receiver': address.receiver,
        'phone': address.phone,
        'fullAddress': address.fullAddress,
        'isDefault': address.isDefault,
      },
    );
    return getAddresses();
  }

  Future<void> deleteAddress(String id) async {
    await _client.delete('${ApiConfig.users}/me/addresses/$id');
  }

  Future<List<Product>> getWishlist() async {
    final data =
        await _client.get('${ApiConfig.users}/me/wishlist')
            as Map<String, dynamic>;
    final list = data['wishlist'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((e) => e['product'])
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  Future<void> addWishlist(String productId) async {
    await _client.post(
      '${ApiConfig.users}/me/wishlist',
      body: {'productId': productId},
    );
  }

  Future<void> removeWishlist(String productId) async {
    await _client.delete('${ApiConfig.users}/me/wishlist/$productId');
  }

  Future<NotificationsPayload> getNotifications() async {
    final data =
        await _client.get('${ApiConfig.users}/me/notifications')
            as Map<String, dynamic>;
    final list = data['notifications'] as List<dynamic>? ?? const [];
    return NotificationsPayload(
      unreadCount: (data['unreadCount'] as num?)?.toInt() ?? 0,
      notifications: list
          .whereType<Map<String, dynamic>>()
          .map(UserNotification.fromJson)
          .toList(),
    );
  }

  Future<void> markNotificationRead(String id) async {
    await _client.patch('${ApiConfig.users}/me/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _client.patch('${ApiConfig.users}/me/notifications/read-all');
  }
}
