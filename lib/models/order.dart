enum OrderStatus {
  pending,
  paid,
  awaitingPayment,
  confirmed,
  processing,
  shipped,
  delivered,
  cancelled,
}

class OrderItem {
  final String productId;
  final String name;
  final String imageUrl;
  final double price;
  final int qty;
  final String? size;
  final String? color;

  const OrderItem({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.qty,
    this.size,
    this.color,
  });

  double get subtotal => price * qty;

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        productId: j['productId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        imageUrl: j['imageUrl'] as String? ?? j['image'] as String? ?? '',
        price: (j['price'] as num?)?.toDouble() ?? 0,
        qty: j['qty'] as int? ?? 1,
        size: j['size'] as String?,
        color: j['color'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'imageUrl': imageUrl,
        'price': price,
        'qty': qty,
        if (size != null) 'size': size,
        if (color != null) 'color': color,
      };
}

class OrderAddress {
  final String fullName;
  final String phone;
  final String line1;
  final String? line2;
  final String city;
  final String country;

  const OrderAddress({
    required this.fullName,
    required this.phone,
    required this.line1,
    this.line2,
    required this.city,
    this.country = 'Cambodia',
  });

  factory OrderAddress.fromJson(Map<String, dynamic> j) => OrderAddress(
        fullName: j['fullName'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        line1: j['line1'] as String? ?? '',
        line2: j['line2'] as String?,
        city: j['city'] as String? ?? '',
        country: j['country'] as String? ?? 'Cambodia',
      );

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'phone': phone,
        'line1': line1,
        if (line2 != null) 'line2': line2,
        'city': city,
        'country': country,
      };

  String get singleLine => '$line1${line2 != null ? ', $line2' : ''}, $city, $country';
}

class Order {
  final String id;
  final String userId;
  final List<OrderItem> items;
  final OrderAddress? address;
  final OrderStatus status;
  final String? paymentMethod;
  final String? paymentTxnId;
  final double subtotal;
  final double shipping;
  final double total;
  final String? trackingNumber;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Order({
    required this.id,
    required this.userId,
    required this.items,
    this.address,
    required this.status,
    this.paymentMethod,
    this.paymentTxnId,
    required this.subtotal,
    required this.shipping,
    required this.total,
    this.trackingNumber,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  factory Order.fromJson(Map<String, dynamic> j) {
    final statusStr = (j['status'] as String? ?? 'pending').toLowerCase();
    final amount = (j['amount'] as num?)?.toDouble() ?? 0;
    final subtotal = (j['subtotal'] as num?)?.toDouble() ?? amount;
    final shipping = (j['shipping'] as num?)?.toDouble() ?? 0;
    final total = (j['total'] as num?)?.toDouble() ?? (subtotal + shipping);
    final status = switch (statusStr) {
      'paid' => OrderStatus.paid,
      'awaitingpayment' => OrderStatus.awaitingPayment,
      'awaiting_payment' => OrderStatus.awaitingPayment,
      'confirmed' => OrderStatus.confirmed,
      'processing' => OrderStatus.processing,
      'shipped' => OrderStatus.shipped,
      'delivered' => OrderStatus.delivered,
      'cancelled' => OrderStatus.cancelled,
      'canceled' => OrderStatus.cancelled,
      _ => OrderStatus.pending,
    };

    return Order(
      id: j['_id'] as String? ?? j['id'] as String? ?? '',
      userId: j['userId'] as String? ?? '',
      items: (j['items'] as List<dynamic>?)?.map((i) => OrderItem.fromJson(i as Map<String, dynamic>)).toList() ?? [],
      address: j['address'] != null ? OrderAddress.fromJson(j['address'] as Map<String, dynamic>) : null,
      status: status,
      paymentMethod: j['paymentMethod'] as String?,
      paymentTxnId: j['paymentTxnId'] as String?,
      subtotal: subtotal,
      shipping: shipping,
      total: total,
      trackingNumber: j['trackingNumber'] as String?,
      notes: j['notes'] as String?,
      createdAt: j['createdAt'] != null ? DateTime.parse(j['createdAt'] as String) : DateTime.now(),
      updatedAt: j['updatedAt'] != null ? DateTime.tryParse(j['updatedAt'] as String) : null,
    );
  }

  String get statusLabel => switch (status) {
        OrderStatus.pending => 'Pending',
      OrderStatus.paid => 'Paid',
        OrderStatus.awaitingPayment => 'Awaiting Payment',
        OrderStatus.confirmed => 'Confirmed',
        OrderStatus.processing => 'Processing',
        OrderStatus.shipped => 'Shipped',
        OrderStatus.delivered => 'Delivered',
        OrderStatus.cancelled => 'Cancelled',
      };

  String get shortId => id.length > 8 ? id.substring(id.length - 8).toUpperCase() : id.toUpperCase();
  String get displayId => 'ORD-$shortId';
}
