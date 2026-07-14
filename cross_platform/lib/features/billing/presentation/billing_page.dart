import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:voice/core/platform/device_capabilities.dart';
import 'package:voice/core/theme/voice_theme.dart';
import 'package:voice/features/billing/application/billing_controller.dart';
import 'package:voice/features/billing/domain/billing_models.dart';
import 'package:voice/shared/presentation/widgets/voice_controls.dart';

enum _BillingSection { overview, plans, invoices }

class BillingPage extends ConsumerStatefulWidget {
  const BillingPage({super.key});

  @override
  ConsumerState<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends ConsumerState<BillingPage> {
  _BillingSection section = _BillingSection.overview;

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingControllerProvider);
    final externalCheckoutAllowed =
        ref.watch(deviceCapabilitiesProvider).platformName != 'iOS';
    return billing.when(
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 72),
        child: Center(
          child: CircularProgressIndicator(
            color: VoiceColors.accent,
            strokeWidth: 2,
          ),
        ),
      ),
      error: (error, stackTrace) => _BillingLoadError(
        onRetry: () => ref.invalidate(billingControllerProvider),
      ),
      data: (state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          _BillingTabs(
            selected: section,
            onSelected: (value) => setState(() => section = value),
          ),
          if (state.notice != null) ...[
            const SizedBox(height: 14),
            _BillingNoticeCard(
              notice: state.notice!,
              checkoutPending: state.checkoutPending,
              onRefresh: state.checkoutPending
                  ? ref
                        .read(billingControllerProvider.notifier)
                        .refreshAfterCheckout
                  : null,
              onDismiss: ref
                  .read(billingControllerProvider.notifier)
                  .dismissNotice,
            ),
          ],
          if (state.snapshot.integrationMode == BillingIntegrationMode.preview)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: _PreviewBillingBanner(),
            ),
          if (!externalCheckoutAllowed)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: _IosBillingBanner(),
            ),
          const SizedBox(height: 18),
          switch (section) {
            _BillingSection.overview => _OverviewSection(
              state: state,
              showPlans: () => setState(() => section = _BillingSection.plans),
              openPortal: ref
                  .read(billingControllerProvider.notifier)
                  .openCustomerPortal,
            ),
            _BillingSection.plans => _PlansSection(
              state: state,
              purchaseAllowed: externalCheckoutAllowed,
              onChoose: (plan) => _showCheckout(context, plan),
            ),
            _BillingSection.invoices => _InvoicesSection(
              state: state,
              openPortal: ref
                  .read(billingControllerProvider.notifier)
                  .openCustomerPortal,
            ),
          },
        ],
      ),
    );
  }

  Future<void> _showCheckout(BuildContext context, BillingPlan plan) {
    return showDialog<void>(
      context: context,
      barrierColor: VoiceColors.ink.withValues(alpha: 0.24),
      builder: (context) => _CheckoutHandoffDialog(plan: plan),
    );
  }
}

class _IosBillingBanner extends StatelessWidget {
  const _IosBillingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F4F1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: VoiceColors.line),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.phone_iphone_rounded,
            size: 17,
            color: VoiceColors.ink2,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'iOS purchases require the App Store billing adapter. Creem checkout is enabled in the direct desktop builds.',
              style: VoiceText.inter(
                12,
                weight: FontWeight.w500,
                color: VoiceColors.ink2,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillingTabs extends StatelessWidget {
  const _BillingTabs({required this.selected, required this.onSelected});

  final _BillingSection selected;
  final ValueChanged<_BillingSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: VoiceColors.pane,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _tab(_BillingSection.overview, 'Overview'),
          _tab(_BillingSection.plans, 'Plans'),
          _tab(_BillingSection.invoices, 'Invoices'),
        ],
      ),
    );
  }

  Widget _tab(_BillingSection value, String label) {
    final active = selected == value;
    return InkWell(
      onTap: () => onSelected(value),
      borderRadius: BorderRadius.circular(7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? VoiceColors.document : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? VoiceColors.line : Colors.transparent,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: VoiceText.inter(
            12.5,
            weight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? VoiceColors.ink : VoiceColors.ink2,
          ),
        ),
      ),
    );
  }
}

class _PreviewBillingBanner extends StatelessWidget {
  const _PreviewBillingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F2E8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x40C58A3C)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.construction_rounded,
            size: 17,
            color: Color(0xFFA36C27),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Preview billing · prices are placeholders until the Voice backend and Creem product IDs are connected.',
              style: VoiceText.inter(
                12,
                weight: FontWeight.w500,
                color: const Color(0xFF795327),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillingNoticeCard extends StatelessWidget {
  const _BillingNoticeCard({
    required this.notice,
    required this.checkoutPending,
    required this.onDismiss,
    this.onRefresh,
  });

  final BillingNotice notice;
  final bool checkoutPending;
  final VoidCallback onDismiss;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final (surface, border, iconColor, icon) = switch (notice.tone) {
      BillingNoticeTone.success => (
        VoiceColors.greenSurface,
        const Color(0x401F7A45),
        VoiceColors.green,
        Icons.check_circle_outline_rounded,
      ),
      BillingNoticeTone.warning => (
        const Color(0xFFF8F2E8),
        const Color(0x40C58A3C),
        const Color(0xFFA36C27),
        Icons.info_outline_rounded,
      ),
      BillingNoticeTone.error => (
        const Color(0xFFFBEDEB),
        const Color(0x45E5483A),
        VoiceColors.accent,
        Icons.error_outline_rounded,
      ),
      BillingNoticeTone.info => (
        const Color(0xFFF4F4F1),
        VoiceColors.line,
        VoiceColors.ink2,
        Icons.open_in_browser_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: iconColor),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      notice.title,
                      style: VoiceText.inter(12.8, weight: FontWeight.w600),
                    ),
                    if (checkoutPending) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: VoiceColors.amber,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  notice.message,
                  style: VoiceText.inter(
                    11.8,
                    color: VoiceColors.ink2,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (onRefresh != null) ...[
            const SizedBox(width: 10),
            VoiceButton(
              label: 'Refresh',
              icon: Icons.refresh_rounded,
              onPressed: onRefresh,
            ),
          ],
          VoiceIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Dismiss',
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    required this.state,
    required this.showPlans,
    required this.openPortal,
  });

  final BillingState state;
  final VoidCallback showPlans;
  final Future<bool> Function() openPortal;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    final subscription = snapshot.subscription;
    final included = snapshot.cloudMinutesIncluded;
    final usage = included == 0
        ? 0.0
        : (snapshot.cloudMinutesUsed / included).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CurrentPlanCard(subscription: subscription, onAction: showPlans),
        const SectionLabel('CLOUD USAGE', top: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      subscription.isPaid
                          ? '${snapshot.cloudMinutesUsed} of $included minutes used'
                          : 'Cloud processing is not active',
                      style: VoiceText.inter(13.5, weight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    subscription.isPaid ? '${(usage * 100).round()}%' : 'LOCAL',
                    style: VoiceText.inter(
                      10.5,
                      weight: FontWeight.w700,
                      color: VoiceColors.ink3,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: usage,
                  minHeight: 6,
                  backgroundColor: VoiceColors.line,
                  color: VoiceColors.accent,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                subscription.isPaid
                    ? 'Usage resets with your next billing period.'
                    : 'Offline transcription remains free on compatible devices. Upgrade only when you want hosted models.',
                style: VoiceText.inter(
                  11.8,
                  color: VoiceColors.ink2,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SectionLabel('PAYMENT & RECEIPTS'),
        SettingsRow(
          title: 'Billing email',
          description: subscription.customerEmail == null
              ? 'Added securely during your first checkout.'
              : 'Receipts and subscription notices are sent here.',
          trailing: Text(
            subscription.customerEmail ?? 'Not set',
            style: VoiceText.inter(12.5, color: VoiceColors.ink2),
          ),
        ),
        SettingsRow(
          title: 'Manage subscription',
          description:
              'Update your payment method, download receipts, or cancel through Creem’s secure portal.',
          trailing: VoiceButton(
            label: subscription.isPaid
                ? 'Open portal'
                : 'Available after purchase',
            icon: subscription.isPaid ? Icons.open_in_new_rounded : null,
            onPressed: subscription.isPaid ? openPortal : null,
          ),
        ),
        const _CreemTrustNote(),
      ],
    );
  }
}

class _CurrentPlanCard extends StatelessWidget {
  const _CurrentPlanCard({required this.subscription, required this.onAction});

  final BillingSubscription subscription;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0x14F0A05A),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0x30E5904D)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset(
              'assets/images/voice_icon.png',
              width: 48,
              height: 48,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        subscription.planName,
                        overflow: TextOverflow.ellipsis,
                        style: VoiceText.fraunces(18, letterSpacing: -0.25),
                      ),
                    ),
                    const SizedBox(width: 9),
                    StatusBadge(
                      subscription.statusLabel,
                      ok: subscription.status != SubscriptionStatus.pastDue,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subscription.isPaid
                      ? 'Cloud transcription and enhanced language models are available.'
                      : 'Private offline transcription on compatible devices. No account required.',
                  style: VoiceText.inter(
                    12.3,
                    color: VoiceColors.ink2,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          VoiceButton(
            label: subscription.isPaid ? 'Change plan' : 'See Cloud Pro',
            filled: !subscription.isPaid,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _PlansSection extends StatelessWidget {
  const _PlansSection({
    required this.state,
    required this.purchaseAllowed,
    required this.onChoose,
  });

  final BillingState state;
  final bool purchaseAllowed;
  final ValueChanged<BillingPlan> onChoose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Keep local free. Pay only for the cloud.',
          style: VoiceText.fraunces(23, letterSpacing: -0.4),
        ),
        const SizedBox(height: 7),
        Text(
          'Voice Local remains open source and works without an account. Cloud Pro adds hosted transcription and language models when you choose them.',
          style: VoiceText.inter(12.7, color: VoiceColors.ink2, height: 1.5),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 620;
            final width = compact
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final plan in state.snapshot.plans)
                  SizedBox(
                    width: width,
                    child: _PlanCard(
                      plan: plan,
                      busy:
                          state.checkoutStatus ==
                              CheckoutFlowStatus.preparing &&
                          state.pendingPlanId == plan.id,
                      current: state.snapshot.subscription.planId == plan.id,
                      purchaseAllowed: purchaseAllowed,
                      onChoose: () => onChoose(plan),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        const _CreemTrustNote(),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.busy,
    required this.current,
    required this.purchaseAllowed,
    required this.onChoose,
  });

  final BillingPlan plan;
  final bool busy;
  final bool current;
  final bool purchaseAllowed;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: plan.recommended
            ? const Color(0x0FE5483A)
            : VoiceColors.document,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: plan.recommended ? const Color(0x55E5483A) : VoiceColors.line,
          width: plan.recommended ? 1.3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.cadence == BillingCadence.monthly ? 'Monthly' : 'Annual',
                  style: VoiceText.inter(12, weight: FontWeight.w700),
                ),
              ),
              if (plan.recommended)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: VoiceColors.accent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'BEST VALUE',
                    style: VoiceText.inter(
                      9.5,
                      weight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                plan.price.formatted,
                style: VoiceText.fraunces(30, letterSpacing: -0.8),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 5),
                child: Text(
                  '/ ${plan.cadenceLabel}',
                  style: VoiceText.inter(11.5, color: VoiceColors.ink3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.description,
            style: VoiceText.inter(11.8, color: VoiceColors.ink2, height: 1.4),
          ),
          const SizedBox(height: 16),
          for (final feature in plan.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: VoiceColors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feature,
                      style: VoiceText.inter(11.8, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: VoiceButton(
              label: current
                  ? 'Current plan'
                  : !purchaseAllowed
                  ? 'App Store setup required'
                  : busy
                  ? 'Preparing…'
                  : 'Choose ${plan.cadence == BillingCadence.monthly ? 'monthly' : 'annual'}',
              filled: !current,
              icon: current ? Icons.check_rounded : Icons.arrow_forward_rounded,
              onPressed: current || busy || !purchaseAllowed ? null : onChoose,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoicesSection extends StatelessWidget {
  const _InvoicesSection({required this.state, required this.openPortal});

  final BillingState state;
  final Future<bool> Function() openPortal;

  @override
  Widget build(BuildContext context) {
    final invoices = state.snapshot.invoices;
    if (invoices.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 54),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: VoiceColors.pane,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                size: 21,
                color: VoiceColors.ink3,
              ),
            ),
            const SizedBox(height: 14),
            Text('No invoices yet', style: VoiceText.fraunces(18)),
            const SizedBox(height: 6),
            Text(
              'Receipts will appear here after your first Cloud Pro payment.',
              textAlign: TextAlign.center,
              style: VoiceText.inter(12.3, color: VoiceColors.ink2),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final invoice in invoices) _InvoiceRow(invoice: invoice),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerRight,
          child: VoiceButton(
            label: 'Open billing portal',
            icon: Icons.open_in_new_rounded,
            onPressed: openPortal,
          ),
        ),
      ],
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.invoice});

  final BillingInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final date = invoice.issuedAt;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: VoiceColors.line2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 18,
            color: VoiceColors.ink3,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice.number,
                  style: VoiceText.inter(13, weight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_monthName(date.month)} ${date.day}, ${date.year}',
                  style: VoiceText.inter(11.8, color: VoiceColors.ink2),
                ),
              ],
            ),
          ),
          StatusBadge(
            invoice.statusLabel,
            ok: invoice.status == InvoiceStatus.paid,
          ),
          const SizedBox(width: 16),
          Text(
            invoice.amount.formatted,
            style: VoiceText.inter(13, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CreemTrustNote extends StatelessWidget {
  const _CreemTrustNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: VoiceColors.ink3,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Secure checkout and billing are handled by Creem, our merchant of record. Voice never receives or stores your card number.',
              style: VoiceText.inter(
                11.5,
                color: VoiceColors.ink3,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutHandoffDialog extends ConsumerWidget {
  const _CheckoutHandoffDialog({required this.plan});

  final BillingPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(billingControllerProvider).value;
    final busy = state?.checkoutStatus == CheckoutFlowStatus.preparing;
    final preview =
        state?.snapshot.integrationMode == BillingIntegrationMode.preview;
    return Dialog(
      backgroundColor: VoiceColors.document,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/images/voice_icon.png',
                      width: 36,
                      height: 36,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Voice checkout',
                      style: VoiceText.fraunces(20, letterSpacing: -0.3),
                    ),
                  ),
                  VoiceIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    onPressed: busy ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'ORDER SUMMARY',
                style: VoiceText.inter(
                  10.5,
                  weight: FontWeight.w700,
                  color: VoiceColors.ink3,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: _cardDecoration(),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: VoiceText.inter(
                              13.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Billed ${plan.cadence == BillingCadence.monthly ? 'monthly' : 'annually'} · cancel anytime',
                            style: VoiceText.inter(
                              11.8,
                              color: VoiceColors.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      plan.price.formatted,
                      style: VoiceText.fraunces(22, letterSpacing: -0.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tax',
                      style: VoiceText.inter(12.2, color: VoiceColors.ink2),
                    ),
                  ),
                  Text(
                    'Calculated at checkout',
                    style: VoiceText.inter(12.2, color: VoiceColors.ink2),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: VoiceButton(
                  label: busy
                      ? 'Preparing secure checkout…'
                      : 'Continue to secure checkout',
                  filled: true,
                  icon: Icons.lock_outline_rounded,
                  onPressed: busy
                      ? null
                      : () async {
                          await ref
                              .read(billingControllerProvider.notifier)
                              .openCheckout(plan.id);
                          if (context.mounted) Navigator.pop(context);
                        },
                ),
              ),
              const SizedBox(height: 12),
              Text(
                preview
                    ? 'Preview mode: connect the billing backend or provide a Creem payment link to open a real checkout.'
                    : 'A branded Creem checkout will open in your browser. Voice will refresh when you return.',
                textAlign: TextAlign.center,
                style: VoiceText.inter(
                  11.2,
                  color: VoiceColors.ink3,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillingLoadError extends StatelessWidget {
  const _BillingLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 28,
              color: VoiceColors.ink3,
            ),
            const SizedBox(height: 12),
            Text('Billing could not load', style: VoiceText.fraunces(18)),
            const SizedBox(height: 10),
            VoiceButton(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: VoiceColors.bg,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: VoiceColors.line),
);

String _monthName(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];
