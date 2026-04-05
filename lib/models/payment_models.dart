enum PaymentStatus { pending, paid, expired, failed, cancelled }

PaymentStatus paymentStatusFromString(String? value) {
  switch ((value ?? '').toLowerCase()) {
    case 'paid':
      return PaymentStatus.paid;
    case 'expired':
      return PaymentStatus.expired;
    case 'failed':
      return PaymentStatus.failed;
    case 'cancelled':
    case 'canceled':
      return PaymentStatus.cancelled;
    default:
      return PaymentStatus.pending;
  }
}

class KhqrTransaction {
  const KhqrTransaction({
    required this.md5,
    required this.qrPayload,
    required this.expiredAt,
    required this.status,
  });

  final String md5;
  final String qrPayload;
  final DateTime expiredAt;
  final PaymentStatus status;

  factory KhqrTransaction.fromJson(Map<String, dynamic> json) {
    return KhqrTransaction(
      md5: json['md5']?.toString() ?? '',
      qrPayload:
          json['qrPayload']?.toString() ?? json['qrString']?.toString() ?? '',
      expiredAt: json['expiredAt'] != null
          ? DateTime.tryParse(json['expiredAt'].toString()) ??
                DateTime.now().add(const Duration(minutes: 3))
          : DateTime.now().add(const Duration(minutes: 3)),
      status: paymentStatusFromString(json['status']?.toString()),
    );
  }
}

class PaymentHistoryItem {
  const PaymentHistoryItem({
    required this.id,
    required this.reference,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String reference;
  final double amount;
  final PaymentStatus status;
  final DateTime createdAt;

  factory PaymentHistoryItem.fromJson(Map<String, dynamic> json) {
    final id = json['_id']?.toString() ?? json['id']?.toString() ?? '';
    return PaymentHistoryItem(
      id: id,
      reference:
          json['reference']?.toString() ?? json['orderId']?.toString() ?? id,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      status: paymentStatusFromString(json['status']?.toString()),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
