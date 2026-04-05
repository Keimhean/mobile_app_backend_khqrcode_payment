import 'package:flutter/material.dart';

import '../models/order.dart';
import '../widgets/order_detail_sheet.dart';
import '../widgets/status_badge.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.order});

  static const routeName = '/order-detail';

  final Order order;

  String get _trackingNumber =>
      order.trackingNumber ??
      'KH-${order.id.toUpperCase()}-${order.createdAt.millisecondsSinceEpoch % 10000}';

  String get _statusActionLabel {
    switch (order.status) {
      case OrderStatus.pending:
      case OrderStatus.paid:
      case OrderStatus.awaitingPayment:
      case OrderStatus.confirmed:
      case OrderStatus.processing:
        return 'View Details';
      case OrderStatus.shipped:
        return 'Track Package';
      case OrderStatus.delivered:
        return 'Buy Again';
      case OrderStatus.cancelled:
        return 'Contact Support';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order ${order.displayId}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Placed ${order.createdAt.toLocal()}'),
              StatusBadge.order(order.status),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tracking Number',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      Text(_trackingNumber),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Shipping Address',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  Text(order.address?.singleLine ?? '-'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...order.items.map(
            (item) => Card(
              child: ListTile(
                title: Text(item.name),
                subtitle: Text('Qty ${item.qty}'),
                trailing: Text('\$${item.subtotal.toStringAsFixed(2)}'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Items Total'),
                      Text('\$${order.subtotal.toStringAsFixed(2)}'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Shipping'),
                      Text(
                        order.shipping == 0
                            ? 'Free'
                            : '\$${order.shipping.toStringAsFixed(2)}',
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Grand Total',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      Text(
                        '\$${order.total.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
            onPressed: () {
              if (order.status == OrderStatus.shipped) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Tracking: $_trackingNumber')),
                );
                return;
              }

              if (order.status == OrderStatus.delivered) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Buy again flow is coming soon.'),
                  ),
                );
                return;
              }

              if (order.status == OrderStatus.cancelled) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please contact support for this order.'),
                  ),
                );
                return;
              }

              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => OrderDetailSheet(order: order),
              );
            },
            child: Text(_statusActionLabel),
          ),
        ),
      ),
    );
  }
}
