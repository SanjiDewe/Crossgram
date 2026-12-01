import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../infrastructure/backend_payment_api.dart';

final class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({
    super.key,
    required this.history,
    this.clock = DateTime.now,
  });

  final PaymentHistory history;
  final DateTime Function() clock;

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

final class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  Timer? _timer;
  late Duration _serverOffset;

  @override
  void initState() {
    super.initState();
    _serverOffset = widget.history.serverTime.difference(
      widget.clock().toUtc(),
    );
    if (widget.history.invoices.any((item) => item.status == 'pending')) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final serverNow = widget.clock().toUtc().add(_serverOffset);
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice dan pembayaran')),
      body: widget.history.invoices.isEmpty
          ? const Center(child: Text('Belum ada invoice.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.history.invoices.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _InvoiceCard(
                invoice: widget.history.invoices[index],
                serverNow: serverNow,
              ),
            ),
    );
  }
}

final class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice, required this.serverNow});

  final PaymentInvoiceSnapshot invoice;
  final DateTime serverNow;

  @override
  Widget build(BuildContext context) {
    final remaining = invoice.expiresAt.difference(serverNow);
    final pendingAndValid =
        invoice.status == 'pending' && remaining > Duration.zero;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              invoice.planCode,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              '${invoice.transferAmount} ${invoice.asset} • ${invoice.network}',
            ),
            Text('Status: ${_statusLabel(invoice)}'),
            if (invoice.status == 'pending') ...[
              const SizedBox(height: 8),
              const Text('Invoice berlaku selama 30 menit'),
              Text(
                pendingAndValid ? 'Sisa waktu: ${_duration(remaining)}' : 'Invoice kedaluwarsa — pembayaran valid tetap direkonsiliasi.',
                key: ValueKey('invoice-timer-${invoice.id}'),
              ),
            ],
            if (invoice.entitlementStatus == 'paid_waiting_capacity') ...[
              const SizedBox(height: 8),
              Text(
                'Pembayaran COMPLETE • menunggu kapasitas '
                '(urutan ${invoice.waitingPosition})',
              ),
            ],
            if (invoice.transactionHashes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Transaksi: ${invoice.transactionHashes.join(', ')}'),
            ],
          ],
        ),
      ),
    );
  }

  static String _statusLabel(PaymentInvoiceSnapshot invoice) {
    return switch (invoice.status) {
      'pending' => 'Menunggu pembayaran',
      'expired' => 'Invoice kedaluwarsa',
      'complete' => 'COMPLETE',
      'manual_review' => 'Pemeriksaan manual Owner',
      'verification_failed' => 'Verifikasi gagal',
      _ => invoice.status,
    };
  }

  static String _duration(Duration value) {
    final seconds = value.inSeconds.clamp(0, 1800);
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainder.toString().padLeft(2, '0')}';
  }
}
