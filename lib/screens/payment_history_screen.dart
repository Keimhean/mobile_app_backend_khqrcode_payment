import 'package:flutter/material.dart';

import '../models/payment_models.dart';
import '../services/payment_service.dart';
import '../widgets/status_badge.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  static const routeName = '/payment-history';

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final PaymentService _service = PaymentService();
  final List<PaymentHistoryItem> _items = [];

  int _page = 1;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final batch = await _service.getHistory(page: _page, pageSize: 10);
      if (!mounted) return;
      setState(() {
        _items.addAll(batch);
        _page += 1;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load payment history: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KHQR History')),
      body: ListView.builder(
        itemCount: _items.length + 1,
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: _loading ? null : _loadMore,
                child: Text(_loading ? 'Loading...' : 'Load More'),
              ),
            );
          }

          final item = _items[index];
          return Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: ListTile(
              title: Text(item.reference),
              subtitle: Text(item.createdAt.toLocal().toString()),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$${item.amount.toStringAsFixed(2)}'),
                  const SizedBox(height: 4),
                  StatusBadge.payment(item.status),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
