import 'package:flutter/material.dart';

import 'main_menu_screen.dart';

class PaymentSuccessArgs {
  const PaymentSuccessArgs({
    required this.orderId,
    required this.amount,
    required this.reference,
  });

  final String orderId;
  final double amount;
  final String reference;
}

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, required this.args});

  static const routeName = '/payment-success';

  final PaymentSuccessArgs args;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment Successful')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 36),
            const CircleAvatar(
              radius: 34,
              backgroundColor: Color(0xFFE9F8F0),
              child: Icon(
                Icons.check_circle,
                size: 40,
                color: Color(0xFF2D9F75),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Payment Confirmed',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            Text(
              'Your KHQR payment has been completed successfully.',
              style: TextStyle(color: Colors.grey.shade700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _line('Order ID', args.orderId),
            _line('Reference', args.reference),
            _line('Amount', '\$${args.amount.toStringAsFixed(2)}'),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  MainMenuScreen.routeName,
                  (_) => false,
                ),
                child: const Text('Continue Shopping'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
