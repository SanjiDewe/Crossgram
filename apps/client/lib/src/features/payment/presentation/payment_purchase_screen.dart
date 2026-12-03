import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../infrastructure/backend_payment_api.dart';
import '../infrastructure/backend_invoice_issuance_api.dart';
import '../infrastructure/backend_payment_options_api.dart';

typedef PaymentInvoiceIssuer = Future<PaymentInvoiceSnapshot> Function(
  PaymentPlanOption plan,
  PaymentRouteOption route,
);

class PaymentPurchaseScreen extends StatefulWidget {
  const PaymentPurchaseScreen({
    super.key,
    required this.loadOptions,
    required this.issueInvoice,
    this.onIssued,
    this.clock = DateTime.now,
  });

  final Future<PaymentOptions> Function() loadOptions;
  final PaymentInvoiceIssuer issueInvoice;
  final Future<void> Function()? onIssued;
  final DateTime Function() clock;

  @override
  State<PaymentPurchaseScreen> createState() => _PaymentPurchaseScreenState();
}

final class _PaymentPurchaseScreenState extends State<PaymentPurchaseScreen> {
  PaymentOptions? _options;
  PaymentPlanOption? _selectedPlan;
  PaymentRouteOption? _selectedRoute;
  PaymentInvoiceSnapshot? _invoice;
  DateTime? _invoiceReceivedAt;
  Timer? _timer;
  bool _loading = true;
  bool _issuing = false;
  String? _errorCode;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Beli paket')),
    body: SafeArea(
      child: _invoice == null
          ? _buildSelection(context)
          : _buildInvoice(context),
    ),
  );

  Widget _buildSelection(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final options = _options;
    if (_errorCode != null || options == null) {
      return _StatusPanel(
        message: 'Pilihan pembayaran belum dapat dimuat.',
        onRetry: _load,
      );
    }
    if (options.routes.isEmpty) {
      return _StatusPanel(
        message: 'Belum ada kombinasi aset dan network yang aktif serta terverifikasi.',
        onRetry: _load,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Pilih paket', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: const ValueKey('payment-plan'),
          initialValue: _selectedPlan?.code,
          decoration: const InputDecoration(
            labelText: 'Paket',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final plan in options.plans)
              DropdownMenuItem(value: plan.code, child: Text(_planLabel(plan))),
          ],
          onChanged: _issuing
              ? null
              : (code) => setState(
                  () => _selectedPlan = options.plans.firstWhere(
                    (plan) => plan.code == code,
                  ),
                ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: const ValueKey('payment-route'),
          initialValue: _selectedRoute?.identity,
          decoration: const InputDecoration(
            labelText: 'Aset dan network',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final route in options.routes)
              DropdownMenuItem(
                value: route.identity,
                child: Text('${route.asset} • ${route.network}'),
              ),
          ],
          onChanged: _issuing
              ? null
              : (identity) => setState(
                  () => _selectedRoute = options.routes.firstWhere(
                    (route) => route.identity == identity,
                  ),
                ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Nominal crypto, fee, alamat tujuan, dan kurs final hanya berasal dari invoice backend yang terverifikasi.',
        ),
        if (_errorCode != null) ...[
          const SizedBox(height: 12),
          Text(
            _safeIssueError(_errorCode!),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _issuing || _selectedPlan == null || _selectedRoute == null
              ? null
              : _issue,
          child: Text(_issuing ? 'Membuat invoice…' : 'Buat invoice'),
        ),
      ],
    );
  }

  Widget _buildInvoice(BuildContext context) {
    final invoice = _invoice!;
    final remaining = _remaining(invoice);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Icon(
          Icons.receipt_long_outlined,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'Invoice siap',
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        _InvoiceLine(label: 'Paket', value: invoice.planCode),
        _InvoiceLine(label: 'Network', value: invoice.network),
        _InvoiceLine(label: 'Aset', value: invoice.asset),
        _InvoiceLine(
          label: 'Nominal diterima',
          value: '${invoice.expectedReceivedAmount} ${invoice.asset}',
        ),
        _InvoiceLine(
          label: 'Fee',
          value: '${invoice.networkFeeAmount} ${invoice.asset}',
        ),
        _InvoiceLine(
          label: 'Jumlah transfer final',
          value: '${invoice.transferAmount} ${invoice.asset}',
          emphasized: true,
        ),
        const SizedBox(height: 12),
        const Text('Alamat tujuan'),
        SelectableText(invoice.recipientAddress),
        if (invoice.tokenContract != null) ...[
          const SizedBox(height: 12),
          const Text('Token contract / asset identifier'),
          SelectableText(invoice.tokenContract!),
        ],
        const SizedBox(height: 20),
        const Text('Invoice berlaku selama 30 menit'),
        Text(
          remaining > Duration.zero
              ? 'Sisa waktu: ${_duration(remaining)}'
              : 'Invoice kedaluwarsa — pembayaran valid tetap direkonsiliasi.',
          key: const ValueKey('issued-invoice-countdown'),
        ),
        const SizedBox(height: 12),
        const Text(
          'Kirim hanya aset dan network yang tertera. Paket aktif hanya setelah backend memverifikasi status final COMPLETE.',
        ),
      ],
    );
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorCode = null;
      });
    }
    try {
      final options = await widget.loadOptions();
      if (!mounted) return;
      setState(() {
        _options = options;
        _selectedPlan = options.plans.isEmpty ? null : options.plans.first;
        _selectedRoute = options.routes.isEmpty ? null : options.routes.first;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorCode = 'payment_options_unavailable';
      });
    }
  }

  Future<void> _issue() async {
    final plan = _selectedPlan;
    final route = _selectedRoute;
    if (plan == null || route == null || _issuing) return;
    setState(() {
      _issuing = true;
      _errorCode = null;
    });
    try {
      final invoice = await widget.issueInvoice(plan, route);
      if (!mounted) return;
      setState(() {
        _invoice = invoice;
        _invoiceReceivedAt = widget.clock().toUtc();
        _issuing = false;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
      try {
        await widget.onIssued?.call();
      } on Object {
        // The invoice remains authoritative even if metadata refresh is delayed.
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _issuing = false;
        _errorCode = error is BackendInvoiceIssuanceError
            ? error.code
            : 'invoice_issuance_failed';
      });
    }
  }

  Duration _remaining(PaymentInvoiceSnapshot invoice) {
    final receivedAt = _invoiceReceivedAt;
    if (receivedAt == null) return Duration.zero;
    final backendValidity = invoice.expiresAt.difference(invoice.createdAt);
    return backendValidity - widget.clock().toUtc().difference(receivedAt);
  }

  static String _planLabel(PaymentPlanOption plan) {
    final days = plan.durationSeconds ~/ Duration.secondsPerDay;
    final sttMinutes = plan.sttSecondsQuota ~/ Duration.secondsPerMinute;
    return '$days hari • ${plan.textCharacterQuota} karakter • $sttMinutes menit STT';
  }

  static String _duration(Duration value) {
    final seconds = value.inSeconds.clamp(0, 1800);
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainder.toString().padLeft(2, '0')}';
  }

  static String _safeIssueError(String code) => switch (code) {
    'payment_options_unavailable' =>
      'Pilihan pembayaran belum tersedia. Coba kembali nanti.',
    'invoice_issuance_conflict' =>
      'Permintaan invoice bentrok. Muat ulang sebelum mencoba lagi.',
    _ => 'Invoice belum dapat dibuat dengan aman. Silakan coba kembali.',
  };
}

final class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => unawaited(onRetry()),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

final class _InvoiceLine extends StatelessWidget {
  const _InvoiceLine({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: emphasized
                ? const TextStyle(fontWeight: FontWeight.bold)
                : null,
          ),
        ),
      ],
    ),
  );
}
