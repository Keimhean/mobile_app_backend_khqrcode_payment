import 'package:flutter/material.dart';

import '../models/order.dart';
import '../models/payment_models.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge.order(this.status, {super.key})
      : paymentStatus = null,
        isOrder = true;

  const StatusBadge.payment(this.paymentStatus, {super.key})
      : status = null,
        isOrder = false;

  final OrderStatus? status;
  final PaymentStatus? paymentStatus;
  final bool isOrder;

  @override
  Widget build(BuildContext context) {
    final label = isOrder ? status!.name : paymentStatus!.name;
    final color = _color(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
      ),
    );
  }

  Color _color(String label) {
    if (label == 'paid' || label == 'delivered') return const Color(0xFF2D9F75);
    if (label == 'expired' || label == 'failed' || label == 'canceled') {
      return const Color(0xFFC63B3B);
    }
    if (label == 'shipping' || label == 'packed') return const Color(0xFF397CC8);
    return const Color(0xFF8A6E3E);
  }
}
