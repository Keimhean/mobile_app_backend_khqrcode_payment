import '../models/order.dart';

final List<Order> mockOrders = [
  Order(
    id: 'ord-1001',
    userId: 'u1',
    items: const [
      OrderItem(
        productId: 'p1',
        name: 'Terracotta Linen Shirt',
        imageUrl: 'https://picsum.photos/seed/kh1/600/600',
        qty: 1,
        price: 29.99,
      ),
      OrderItem(
        productId: 'p2',
        name: 'Bamboo Carry Tote',
        imageUrl: 'https://picsum.photos/seed/kh2/600/600',
        qty: 2,
        price: 18.50,
      ),
    ],
    status: OrderStatus.shipped,
    paymentMethod: 'khqr',
    subtotal: 66.99,
    shipping: 0,
    total: 66.99,
    trackingNumber: 'KH-TRACK-1001',
    address: OrderAddress(
      fullName: 'Keim Hean',
      phone: '+855 12 345 678',
      line1: 'Chamkar Mon',
      city: 'Phnom Penh',
    ),
    createdAt: DateTime(2026, 2, 18),
  ),
  Order(
    id: 'ord-1002',
    userId: 'u1',
    items: const [
      OrderItem(
        productId: 'p3',
        name: 'Street Runner Sneaker',
        imageUrl: 'https://picsum.photos/seed/kh3/600/600',
        qty: 1,
        price: 54.00,
      ),
    ],
    status: OrderStatus.delivered,
    paymentMethod: 'cod',
    subtotal: 54.00,
    shipping: 0,
    total: 54.00,
    trackingNumber: 'KH-TRACK-1002',
    address: OrderAddress(
      fullName: 'Keim Hean',
      phone: '+855 12 345 678',
      line1: 'Svay Dangkum',
      city: 'Siem Reap',
    ),
    createdAt: DateTime(2026, 1, 2),
  ),
];
