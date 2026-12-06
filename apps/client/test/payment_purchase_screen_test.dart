import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_api.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_options_api.dart';
import 'package:sanovabase_client/src/features/payment/presentation/payment_purchase_screen.dart';

void main() {
  testWidgets(
    'issues only the selected verified option and shows exact transfer',
    (tester) async {
      const plan = PaymentPlanOption(
        code: 'sanovabase_7d',
        durationSeconds: 604800,
        textCharacterQuota: 80000,
        sttSecondsQuota: 3600,
      );
      const route = PaymentRouteOption(
        network: 'ethereum-mainnet',
        asset: 'USDC',
        tokenContract: 'test-contract',
      );
      PaymentPlanOption? issuedPlan;
      PaymentRouteOption? issuedRoute;
      var refreshCalls = 0;
      final createdAt = DateTime.utc(2026, 12, 3, 1);
      final invoice = PaymentInvoiceSnapshot(
        id: 'invoice-1',
        planCode: plan.code,
        status: 'pending',
        completionMode: null,
        network: route.network,
        asset: route.asset,
        tokenContract: route.tokenContract,
        recipientAddress: 'owner-address',
        fiatCurrency: 'USD',
        fiatAmount: '10.00000000',
        quotedAssetPerFiat: '1.000000000000000000',
        expectedReceivedAmount: '10.000000000000000000',
        networkFeeAmount: '0.100000000000000000',
        transferAmount: '10.100000000000000000',
        priceSource: 'configured-source',
        priceObservedAt: createdAt,
        createdAt: createdAt,
        expiresAt: createdAt.add(const Duration(minutes: 30)),
        completedAt: null,
        entitlementStatus: null,
        waitingPosition: null,
        transactionHashes: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentPurchaseScreen(
            loadOptions: () async =>
                const PaymentOptions(plans: [plan], routes: [route]),
            issueInvoice: (selectedPlan, selectedRoute) async {
              issuedPlan = selectedPlan;
              issuedRoute = selectedRoute;
              return invoice;
            },
            onIssued: () async => refreshCalls += 1,
            clock: () => createdAt,
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('7 days • 80000 characters • 60 STT minutes'),
        findsOneWidget,
      );
      expect(find.text('USDC • ethereum-mainnet'), findsOneWidget);
      await tester.tap(find.text('Create invoice'));
      await tester.pump();

      expect(issuedPlan, same(plan));
      expect(issuedRoute, same(route));
      expect(refreshCalls, 1);
      expect(find.text('10.100000000000000000 USDC'), findsOneWidget);
      expect(find.text('owner-address'), findsOneWidget);
      expect(find.text('Time remaining: 30:00'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('does not fabricate routes when none are active', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PaymentPurchaseScreen(
          loadOptions: () async => const PaymentOptions(
            plans: [
              PaymentPlanOption(
                code: 'sanovabase_7d',
                durationSeconds: 604800,
                textCharacterQuota: 80000,
                sttSecondsQuota: 3600,
              ),
            ],
            routes: [],
          ),
          issueInvoice: (_, _) => throw StateError('must not issue'),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('No verified asset and network combinations are available.'),
      findsOneWidget,
    );
    expect(find.text('Create invoice'), findsNothing);
  });
}
