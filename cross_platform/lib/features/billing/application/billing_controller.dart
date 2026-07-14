import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:voice/features/billing/data/creem_billing_repository.dart';
import 'package:voice/features/billing/domain/billing_models.dart';
import 'package:voice/features/billing/domain/billing_repository.dart';

enum CheckoutFlowStatus {
  idle,
  preparing,
  awaitingReturn,
  refreshing,
  openingPortal,
  setupRequired,
  failed,
}

enum BillingNoticeTone { info, success, warning, error }

class BillingNotice {
  const BillingNotice({
    required this.id,
    required this.title,
    required this.message,
    required this.tone,
  });

  final int id;
  final String title;
  final String message;
  final BillingNoticeTone tone;
}

class BillingState {
  const BillingState({
    required this.snapshot,
    this.checkoutStatus = CheckoutFlowStatus.idle,
    this.pendingPlanId,
    this.notice,
  });

  final BillingSnapshot snapshot;
  final CheckoutFlowStatus checkoutStatus;
  final String? pendingPlanId;
  final BillingNotice? notice;

  bool get checkoutPending =>
      checkoutStatus == CheckoutFlowStatus.awaitingReturn ||
      checkoutStatus == CheckoutFlowStatus.refreshing;

  BillingState copyWith({
    BillingSnapshot? snapshot,
    CheckoutFlowStatus? checkoutStatus,
    String? pendingPlanId,
    bool clearPendingPlan = false,
    BillingNotice? notice,
    bool clearNotice = false,
  }) {
    return BillingState(
      snapshot: snapshot ?? this.snapshot,
      checkoutStatus: checkoutStatus ?? this.checkoutStatus,
      pendingPlanId: clearPendingPlan
          ? null
          : pendingPlanId ?? this.pendingPlanId,
      notice: clearNotice ? null : notice ?? this.notice,
    );
  }
}

abstract interface class ExternalLinkLauncher {
  Future<bool> open(Uri uri);
}

class SystemExternalLinkLauncher implements ExternalLinkLauncher {
  const SystemExternalLinkLauncher();

  @override
  Future<bool> open(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

final externalLinkLauncherProvider = Provider<ExternalLinkLauncher>(
  (ref) => const SystemExternalLinkLauncher(),
  name: 'externalLinkLauncherProvider',
);

class BillingController extends AsyncNotifier<BillingState> {
  int _noticeId = 0;

  @override
  Future<BillingState> build() async {
    final snapshot = await ref.watch(billingRepositoryProvider).loadBilling();
    return BillingState(snapshot: snapshot);
  }

  Future<bool> openCheckout(String planId) async {
    final current = state.value;
    if (current == null ||
        current.checkoutStatus == CheckoutFlowStatus.preparing) {
      return false;
    }
    state = AsyncData(
      current.copyWith(
        checkoutStatus: CheckoutFlowStatus.preparing,
        pendingPlanId: planId,
        clearNotice: true,
      ),
    );
    try {
      final uri = await ref
          .read(billingRepositoryProvider)
          .createCheckout(planId);
      final opened = await ref.read(externalLinkLauncherProvider).open(uri);
      if (!opened) {
        throw const BillingRequestException(
          'Voice could not open the secure checkout in your browser.',
        );
      }
      state = AsyncData(
        state.requireValue.copyWith(
          checkoutStatus: CheckoutFlowStatus.awaitingReturn,
          notice: _notice(
            'Checkout opened',
            'Complete payment in your browser, then return to Voice. We will refresh your subscription automatically.',
            BillingNoticeTone.info,
          ),
        ),
      );
      return true;
    } on BillingSetupRequiredException catch (error) {
      _setFailure(
        CheckoutFlowStatus.setupRequired,
        'Connect Creem to continue',
        error.message,
        BillingNoticeTone.warning,
      );
    } catch (error) {
      _setFailure(
        CheckoutFlowStatus.failed,
        'Checkout could not open',
        error is BillingRequestException
            ? error.message
            : 'Please check your connection and try again.',
        BillingNoticeTone.error,
      );
    }
    return false;
  }

  Future<void> refreshAfterCheckout() async {
    final current = state.value;
    if (current == null || !current.checkoutPending) return;
    state = AsyncData(
      current.copyWith(checkoutStatus: CheckoutFlowStatus.refreshing),
    );
    try {
      final snapshot = await ref.read(billingRepositoryProvider).loadBilling();
      if (snapshot.subscription.isPaid) {
        state = AsyncData(
          state.requireValue.copyWith(
            snapshot: snapshot,
            checkoutStatus: CheckoutFlowStatus.idle,
            clearPendingPlan: true,
            notice: _notice(
              'Voice Cloud Pro is ready',
              'Your subscription has been confirmed and cloud features are now available.',
              BillingNoticeTone.success,
            ),
          ),
        );
      } else {
        state = AsyncData(
          state.requireValue.copyWith(
            snapshot: snapshot,
            checkoutStatus: CheckoutFlowStatus.awaitingReturn,
            notice: _notice(
              'Waiting for confirmation',
              'No completed payment is visible yet. Finish checkout or try refreshing again in a moment.',
              BillingNoticeTone.info,
            ),
          ),
        );
      }
    } catch (_) {
      state = AsyncData(
        state.requireValue.copyWith(
          checkoutStatus: CheckoutFlowStatus.awaitingReturn,
          notice: _notice(
            'Could not refresh billing',
            'Your checkout is safe. Reconnect and refresh the subscription status again.',
            BillingNoticeTone.error,
          ),
        ),
      );
    }
  }

  Future<bool> openCustomerPortal() async {
    final current = state.value;
    if (current == null) return false;
    state = AsyncData(
      current.copyWith(
        checkoutStatus: CheckoutFlowStatus.openingPortal,
        clearNotice: true,
      ),
    );
    try {
      final uri = await ref
          .read(billingRepositoryProvider)
          .createCustomerPortal();
      final opened = await ref.read(externalLinkLauncherProvider).open(uri);
      if (!opened) {
        throw const BillingRequestException(
          'Voice could not open the customer portal.',
        );
      }
      state = AsyncData(
        state.requireValue.copyWith(
          checkoutStatus: CheckoutFlowStatus.idle,
          notice: _notice(
            'Billing portal opened',
            'Manage your payment method, invoices, or subscription securely with Creem.',
            BillingNoticeTone.info,
          ),
        ),
      );
      return true;
    } on BillingSetupRequiredException catch (error) {
      _setFailure(
        CheckoutFlowStatus.setupRequired,
        'Portal is not connected',
        error.message,
        BillingNoticeTone.warning,
      );
    } catch (_) {
      _setFailure(
        CheckoutFlowStatus.failed,
        'Portal could not open',
        'Please check your connection and try again.',
        BillingNoticeTone.error,
      );
    }
    return false;
  }

  void dismissNotice() {
    final current = state.value;
    if (current != null) state = AsyncData(current.copyWith(clearNotice: true));
  }

  void _setFailure(
    CheckoutFlowStatus status,
    String title,
    String message,
    BillingNoticeTone tone,
  ) {
    state = AsyncData(
      state.requireValue.copyWith(
        checkoutStatus: status,
        clearPendingPlan: true,
        notice: _notice(title, message, tone),
      ),
    );
  }

  BillingNotice _notice(String title, String message, BillingNoticeTone tone) {
    return BillingNotice(
      id: ++_noticeId,
      title: title,
      message: message,
      tone: tone,
    );
  }
}

final billingControllerProvider =
    AsyncNotifierProvider<BillingController, BillingState>(
      BillingController.new,
      name: 'billingControllerProvider',
    );

final billingCheckoutPendingProvider = Provider<bool>((ref) {
  return ref.watch(billingControllerProvider).value?.checkoutPending ?? false;
}, name: 'billingCheckoutPendingProvider');
