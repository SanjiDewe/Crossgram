import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_api.dart';
import 'package:sanovabase_client/src/features/payment/presentation/payment_history_screen.dart';

final class MutableClock {
  MutableClock(this.value);

  DateTime value;
  DateTime call() => value;
}

PaymentInvoiceSnapshot invoice({
  required String status,
  String? entitlementStatus,
  int? waitingPosition,
}) {
  final complete = status == 'complete';
  return PaymentInvoiceSnapshot(
    id: '11111111-1111-4111-8111-111111111111',
    planCode: 'sanovabase_14d',
    status: status,
    completionMode: complete ? 'chain' : null,
    network: 'ethereum-mainnet',
    asset: 'USDC',
    tokenContract: '0xasset-contract',
    recipientAddress: '0xowner',
    fiatCurrency: 'USD',
    fiatAmount: '10.00000000',
    quotedAssetPerFiat: '1.000000000000000000',
    expectedReceivedAmount: '10.000000000000000000',
    networkFeeAmount: '0.100000000000000000',
    transferAmount: '10.100000000000000000',
    priceSource: 'configured-source',
    priceObservedAt: DateTime.utc(2026, 11, 30),
    createdAt: DateTime.utc(2026, 11, 30),
    expiresAt: DateTime.utc(2026, 11, 30, 0, 30),
    completedAt: complete ? DateTime.utc(2026, 11, 30, 0, 5) : null,
    entitlementStatus: entitlementStatus,
    waitingPosition: waitingPosition,
    transactionHashes: complete ? const ['0xtransaction'] : const [],
  );
}

void main() {
  testWidgets('pending invoice countdown follows calibrated server time', (
    tester,
  ) async {
    final clock = MutableClock(DateTime.utc(2026, 11, 30));
    await tester.pumpWidget(
      MaterialApp(
        home: PaymentHistoryScreen(
          history: PaymentHistory(
            serverTime: DateTime.utc(2026, 11, 30),
            invoiceValiditySeconds: 1800,
            invoices: [invoice(status: 'pending')],
          ),
          clock: clock.call,
        ),
      ),
    );

    expect(find.text('Invoice is valid for 30 minutes'), findsOneWidget);
    expect(find.text('Time remaining: 30:00'), findsOneWidget);

    clock.value = DateTime.utc(2026, 11, 30, 0, 10);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Time remaining: 20:00'), findsOneWidget);

    clock.value = DateTime.utc(2026, 11, 30, 0, 31);
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('Invoice expired — valid payments are still reconciled.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'complete waiting entitlement is stated without false activation',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PaymentHistoryScreen(
            history: PaymentHistory(
              serverTime: DateTime.utc(2026, 11, 30),
              invoiceValiditySeconds: 1800,
              invoices: [
                invoice(
                  status: 'complete',
                  entitlementStatus: 'paid_waiting_capacity',
                  waitingPosition: 2,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Status: COMPLETE'), findsOneWidget);
      expect(
        find.text('Payment COMPLETE • waiting for capacity (position 2)'),
        findsOneWidget,
      );
      expect(find.text('Transactions: 0xtransaction'), findsOneWidget);
    },
  );

  testWidgets('empty history remains honest', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PaymentHistoryScreen(
          history: PaymentHistory(
            serverTime: DateTime.utc(2026, 11, 30),
            invoiceValiditySeconds: 1800,
            invoices: const [],
          ),
        ),
      ),
    );
    expect(find.text('No invoices yet.'), findsOneWidget);
  });
}
