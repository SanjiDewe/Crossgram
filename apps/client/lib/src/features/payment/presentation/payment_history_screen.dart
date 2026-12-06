import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';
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
      appBar: AppBar(title: Text(appLocalizationsOf(context).invoiceHistory)),
      body: widget.history.invoices.isEmpty
          ? Center(child: Text(appLocalizationsOf(context).noInvoices))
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
            Text(
              appLocalizationsOf(context)
                  .invoiceStatus(_statusLabel(invoice.status, context)),
            ),
            if (invoice.status == 'pending') ...[
              const SizedBox(height: 8),
              Text(appLocalizationsOf(context).invoiceValid30Minutes),
              Text(
                pendingAndValid
                    ? appLocalizationsOf(context)
                          .remainingTime(_duration(remaining))
                    : appLocalizationsOf(context).invoiceCountdownExpired,
                key: ValueKey('invoice-timer-${invoice.id}'),
              ),
            ],
            if (invoice.entitlementStatus == 'paid_waiting_capacity') ...[
              const SizedBox(height: 8),
              Text(
                appLocalizationsOf(context)
                    .waitingPosition(invoice.waitingPosition ?? 0),
              ),
            ],
            if (invoice.transactionHashes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                appLocalizationsOf(context)
                    .transactions(invoice.transactionHashes.join(', ')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _statusLabel(String status, BuildContext context) {
    final l10n = appLocalizationsOf(context);
    return switch (status) {
      'pending' => l10n.invoicePending,
      'expired' => l10n.invoiceExpired,
      'complete' => 'COMPLETE',
      'manual_review' => l10n.ownerManualReview,
      'verification_failed' => l10n.verificationFailed,
      _ => status,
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
