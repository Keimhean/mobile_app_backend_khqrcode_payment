import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/payment_models.dart';
import '../providers/cart_provider.dart';
import '../services/payment_service.dart';
import 'main_menu_screen.dart';
import 'payment_success_screen.dart';

class KhqrPaymentArgs {
  const KhqrPaymentArgs({required this.orderId, required this.amount});

  final String orderId;
  final double amount;
}

class KhqrPaymentScreen extends StatefulWidget {
  const KhqrPaymentScreen({super.key, required this.args});

  static const routeName = '/khqr-payment';

  final KhqrPaymentArgs args;

  @override
  State<KhqrPaymentScreen> createState() => _KhqrPaymentScreenState();
}

class _KhqrPaymentScreenState extends State<KhqrPaymentScreen> {
  final PaymentService _paymentService = PaymentService();

  KhqrTransaction? _transaction;
  PaymentStatus _status = PaymentStatus.pending;
  String? _errorMessage;
  int _remainingSeconds = 0;

  Timer? _ticker;
  Timer? _poller;
  bool _showMerchantQr = false;
  bool _didNavigateSuccess = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final tx = await _paymentService.createKhqr(
        orderId: widget.args.orderId,
        amount: widget.args.amount,
      );

      if (!mounted) return;

      setState(() {
        _transaction = tx;
        _remainingSeconds = tx.expiredAt.difference(DateTime.now()).inSeconds;
        _status = tx.status;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = PaymentStatus.failed;
        _errorMessage = e.toString();
      });
      return;
    }

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final left =
          (_transaction?.expiredAt.difference(DateTime.now()).inSeconds ?? 0)
              .clamp(0, 99999);
      setState(() => _remainingSeconds = left);
      if (left <= 0 && _status == PaymentStatus.pending) {
        setState(() => _status = PaymentStatus.expired);
      }
    });

    _poller = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (_transaction == null || _status != PaymentStatus.pending) return;
      PaymentStatus latest;
      try {
        latest = await _paymentService.getStatusByMd5(_transaction!.md5);
      } catch (_) {
        return;
      }
      if (!mounted) return;
      if (latest != PaymentStatus.pending) {
        setState(() => _status = latest);
        if (latest == PaymentStatus.paid) {
          context.read<CartProvider>().clear();
          if (!_didNavigateSuccess) {
            _didNavigateSuccess = true;
            _ticker?.cancel();
            _poller?.cancel();
            Navigator.pushReplacementNamed(
              context,
              PaymentSuccessScreen.routeName,
              arguments: PaymentSuccessArgs(
                orderId: widget.args.orderId,
                amount: widget.args.amount,
                reference: _transaction?.md5 ?? '',
              ),
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _poller?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tx = _transaction;
    return Scaffold(
      appBar: AppBar(title: const Text('KHQR Payment')),
      body: tx == null
          ? Center(
              child: _errorMessage == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 36),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to create KHQR payment',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _start,
                            child: const Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBDD),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: Color(0xFFD4622A),
                          child: Text(
                            'B',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Bakong KHQR',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Amount: \$${widget.args.amount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        alignment: Alignment.topRight,
                        children: [
                          Container(
                            color: Colors.white,
                            child: _showMerchantQr
                                ? Image.asset(
                                    'assets/images/merchant_qr.png',
                                    width: 260,
                                    height: 260,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stack) => Container(
                                      width: 260,
                                      height: 260,
                                      color: Colors.grey.shade100,
                                      child: const Center(
                                        child: Text('merchant_qr.png not found'),
                                      ),
                                    ),
                                  )
                                : QrImageView(
                                    data: tx.qrPayload,
                                    size: 260,
                                    backgroundColor: Colors.white,
                                  ),
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: IconButton(
                              icon: Icon(
                                _showMerchantQr ? Icons.qr_code : Icons.image,
                                size: 20,
                              ),
                              tooltip: _showMerchantQr
                                  ? 'Show generated QR'
                                  : 'Show merchant QR image',
                              onPressed: () => setState(() => _showMerchantQr = !_showMerchantQr),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Time left: ${_remainingSeconds}s'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: const [
                      _BankChip(label: 'ABA'),
                      _BankChip(label: 'ACLEDA'),
                      _BankChip(label: 'Wing'),
                      _BankChip(label: 'Canadia'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Status: ${_status.name.toUpperCase()}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _status == PaymentStatus.paid
                          ? const Color(0xFF2D9F75)
                          : (_status == PaymentStatus.pending
                                ? Colors.black87
                                : const Color(0xFFC63B3B)),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        MainMenuScreen.routeName,
                        (_) => false,
                      ),
                      child: Text(
                        _status == PaymentStatus.paid
                            ? 'Back to Home'
                            : 'Close',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _BankChip extends StatelessWidget {
  const _BankChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
