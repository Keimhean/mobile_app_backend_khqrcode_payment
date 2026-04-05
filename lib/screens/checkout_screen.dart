import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/order_service.dart';
import 'khqr_payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  static const routeName = '/checkout';

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _service = OrderService();

  int _paymentMethod = 0; // 0: khqr, 1: cod
  bool _placing = false;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final user = context.watch<AuthProvider>().user;
    final addresses = user?.addresses ?? const <Address>[];
    final defaultAddress = addresses.firstWhere(
      (a) => a.isDefault,
      orElse: () => addresses.isNotEmpty
          ? addresses.first
          : const Address(
              id: 'manual',
              label: 'Home',
              receiver: '',
              phone: '',
              fullAddress: '',
            ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cart.isEmpty
          ? const Center(child: Text('Your cart is empty.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Delivery Address',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    title: Text(
                      defaultAddress.receiver.isEmpty
                          ? (user?.name ?? 'Customer')
                          : defaultAddress.receiver,
                    ),
                    subtitle: Text(
                      defaultAddress.fullAddress.isEmpty
                          ? 'No address set, using default location at delivery call.'
                          : defaultAddress.fullAddress,
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9F8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Default',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Payment Method',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(
                      value: 0,
                      label: Text('KHQR / Bakong'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      label: Text('Cash on Delivery'),
                    ),
                  ],
                  selected: {_paymentMethod},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    setState(() => _paymentMethod = selection.first);
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Items',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ...cart.items.map(
                  (item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.product.name),
                    subtitle: Text(
                      '${item.selectedSize ?? '-'} • Qty ${item.qty}',
                    ),
                    trailing: Text('\$${item.subtotal.toStringAsFixed(2)}'),
                  ),
                ),
                const Divider(height: 24),
                _row('Subtotal', cart.subtotal),
                _row('Shipping', cart.shipping),
                const SizedBox(height: 6),
                _row('Total', cart.grandTotal, bold: true),
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _placing
                        ? null
                        : () => _placeOrder(context, cart, defaultAddress),
                    child: _placing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.3,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Place Order • \$${cart.grandTotal.toStringAsFixed(2)}',
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _row(String label, double value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value == 0 && label == 'Shipping'
                ? 'Free'
                : '\$${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder(
    BuildContext context,
    CartProvider cart,
    Address address,
  ) async {
    setState(() => _placing = true);
    try {
      final items = OrderService.fromCartItems(cart.items);
      final order = await _service.placeOrder(
        items: items,
        addressId: address.id,
        paymentMethod: _paymentMethod == 0 ? 'khqr' : 'cod',
      );

      if (!context.mounted) return;

      if (_paymentMethod == 0) {
        await Navigator.pushNamed(
          context,
          KhqrPaymentScreen.routeName,
          arguments: KhqrPaymentArgs(
            orderId: order.id,
            amount: cart.grandTotal,
          ),
        );
        return;
      }

      cart.clear();
      if (!context.mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Order failed: $e')));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }
}
