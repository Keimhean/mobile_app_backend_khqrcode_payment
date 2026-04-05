import 'package:flutter/foundation.dart';

class ApiConfig {
  // Override at runtime when needed:
  // flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4001
  static String get baseUrl {
    const fromDefine = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (fromDefine.isNotEmpty) return fromDefine;

    if (kIsWeb) return 'http://localhost:4001';

    // Android emulator reaches host machine via 10.0.2.2.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4001';
    }

    // iOS simulator / macOS / others on local machine.
    return 'http://localhost:4001';
  }

  static const String auth = '/api/auth';
  static const String users = '/api/users';
  static const String products = '/api/products';
  static const String categories = '/api/categories';
  static const String banners = '/api/banners';
  static const String orders = '/api/orders';
  static const String payments = '/api/payments';

  static const String placeOrder = orders;
  static const String khqrCreate = '$payments/khqr/create';
  static const String khqrStatusByMd5 = '$payments/khqr/status/md5';
  static const String khqrCancel = '$payments/khqr/cancel';
  static const String paymentHistory = '$payments/history';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 6);
}
