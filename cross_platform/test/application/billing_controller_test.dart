import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:voice/features/billing/application/billing_controller.dart';
import 'package:voice/features/billing/data/creem_billing_repository.dart';
import 'package:voice/features/billing/domain/billing_models.dart';
import 'package:voice/features/billing/domain/billing_repository.dart';

void main() {
  test(
    'checkout launch stays pending until the server confirms payment',
    () async {
      final repository = _FakeBillingRepository();
      final launcher = _FakeLinkLauncher();
      final container = ProviderContainer(
        overrides: [
          billingRepositoryProvider.overrideWithValue(repository),
          externalLinkLauncherProvider.overrideWithValue(launcher),
        ],
      );
      addTearDown(container.dispose);

      await container.read(billingControllerProvider.future);
      final opened = await container
          .read(billingControllerProvider.notifier)
          .openCheckout('voice_pro_monthly');

      final state = container.read(billingControllerProvider).requireValue;
      expect(opened, isTrue);
      expect(launcher.opened, Uri.parse('https://checkout.creem.test/session'));
      expect(state.checkoutStatus, CheckoutFlowStatus.awaitingReturn);
      expect(state.checkoutPending, isTrue);
      expect(state.notice?.title, 'Checkout opened');
    },
  );

  test('confirmed subscription clears the checkout indicator', () async {
    final repository = _FakeBillingRepository();
    final container = ProviderContainer(
      overrides: [
        billingRepositoryProvider.overrideWithValue(repository),
        externalLinkLauncherProvider.overrideWithValue(_FakeLinkLauncher()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(billingControllerProvider.future);
    final controller = container.read(billingControllerProvider.notifier);
    await controller.openCheckout('voice_pro_monthly');
    repository.paid = true;
    await controller.refreshAfterCheckout();

    final state = container.read(billingControllerProvider).requireValue;
    expect(state.snapshot.subscription.status, SubscriptionStatus.active);
    expect(state.checkoutStatus, CheckoutFlowStatus.idle);
    expect(state.checkoutPending, isFalse);
    expect(state.notice?.title, 'Voice Cloud Pro is ready');
  });

  test('money uses a compact customer-facing format', () {
    expect(const Money(cents: 1600).formatted, r'$16');
    expect(const Money(cents: 1650).formatted, r'$16.50');
    expect(const Money(cents: 14400, currency: 'EUR').formatted, '€144');
  });
}

class _FakeBillingRepository implements BillingRepository {
  bool paid = false;

  @override
  Future<Uri> createCheckout(String planId) async {
    expect(planId, 'voice_pro_monthly');
    return Uri.parse('https://checkout.creem.test/session');
  }

  @override
  Future<Uri> createCustomerPortal() async {
    return Uri.parse('https://creem.test/portal');
  }

  @override
  Future<BillingSnapshot> loadBilling() async {
    return BillingSnapshot(
      integrationMode: BillingIntegrationMode.live,
      plans: const [
        BillingPlan(
          id: 'voice_pro_monthly',
          name: 'Voice Cloud Pro',
          description: 'Cloud models',
          price: Money(cents: 1600),
          cadence: BillingCadence.monthly,
          features: ['Enhanced transcription'],
        ),
      ],
      subscription: paid
          ? const BillingSubscription(
              status: SubscriptionStatus.active,
              planName: 'Voice Cloud Pro',
              planId: 'voice_pro_monthly',
              customerEmail: 'person@example.com',
            )
          : const BillingSubscription.free(),
      invoices: const [],
      cloudMinutesIncluded: paid ? 900 : 0,
    );
  }
}

class _FakeLinkLauncher implements ExternalLinkLauncher {
  Uri? opened;

  @override
  Future<bool> open(Uri uri) async {
    opened = uri;
    return true;
  }
}
