import '../config/api_config.dart';
import '../models/payment_models.dart';
import 'http_client.dart';

class PaymentService {
  final HttpClient _client = HttpClient();

  Future<KhqrTransaction> createKhqr({
    required String orderId,
    required double amount,
  }) async {
    final data =
        await _client.post(
              ApiConfig.khqrCreate,
              body: {'orderId': orderId, 'amount': amount},
            )
            as Map<String, dynamic>;
    return KhqrTransaction.fromJson(data);
  }

  Future<PaymentStatus> getStatusByMd5(String md5) async {
    final data =
        await _client.getWithQuery(
              ApiConfig.khqrStatusByMd5,
              query: {'md5': md5},
            )
            as Map<String, dynamic>;
    return paymentStatusFromString(data['status']?.toString());
  }

  Future<bool> cancel(String md5) async {
    await _client.post(ApiConfig.khqrCancel, body: {'md5': md5});
    return true;
  }

  Future<List<PaymentHistoryItem>> getHistory({
    int page = 1,
    int pageSize = 10,
  }) async {
    final data = await _client.getWithQuery(
      ApiConfig.paymentHistory,
      query: {'page': '$page', 'pageSize': '$pageSize'},
    );

    if (data is List) {
      return data
          .map((e) => PaymentHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    if (data is Map<String, dynamic>) {
      final list =
          data['payments'] as List<dynamic>? ??
          data['items'] as List<dynamic>? ??
          const [];
      return list
          .map((e) => PaymentHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return const [];
  }
}
