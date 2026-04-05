import '../config/api_config.dart';
import '../data/mock_orders.dart';
import '../models/order.dart';
import '../providers/cart_provider.dart';
import 'http_client.dart';

class OrderService {
  final HttpClient _client = HttpClient();

  Future<List<Order>> getMyOrders() async {
    try {
      final data = await _client.get(ApiConfig.orders);
      final raw = data is List<dynamic>
          ? data
          : (data as Map<String, dynamic>)['orders'] as List<dynamic>? ??
                const [];

      final orders = raw
          .whereType<Map<String, dynamic>>()
          .map(Order.fromJson)
          .toList();

      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (_) {
      return mockOrders;
    }
  }

  Future<Order> getOrder(String id) async {
    final items = await getMyOrders();
    return items.firstWhere(
      (e) => e.id == id,
      orElse: () => items.isNotEmpty ? items.first : mockOrders.first,
    );
  }

  Future<Order> placeOrder({
    required List<OrderItem> items,
    required String addressId,
    required String paymentMethod,
  }) async {
    final subtotal = items.fold<double>(0, (sum, item) => sum + item.subtotal);
    final shipping = subtotal >= 50 ? 0.0 : 2.5;

    return Order(
      id: 'ord-${DateTime.now().millisecondsSinceEpoch}',
      userId: 'u1',
      items: items,
      status: paymentMethod == 'khqr'
          ? OrderStatus.awaitingPayment
          : OrderStatus.pending,
      paymentMethod: paymentMethod,
      subtotal: subtotal,
      shipping: shipping,
      total: subtotal + shipping,
      createdAt: DateTime.now(),
    );
  }

  Future<bool> cancelOrder(String id) async {
    return true;
  }

  static List<OrderItem> fromCartItems(List<CartItem> items) {
    return items
        .map(
          (c) => OrderItem(
            productId: c.product.id,
            name: c.product.name,
            imageUrl: c.product.imageUrl,
            price: c.product.price,
            qty: c.qty,
            size: c.selectedSize,
            color: c.selectedColor,
          ),
        )
        .toList();
  }
}
