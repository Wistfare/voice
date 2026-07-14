enum BillingCadence { monthly, yearly }

enum SubscriptionStatus { free, trialing, active, pastDue, canceled }

enum InvoiceStatus { paid, open, voided, refunded }

enum BillingIntegrationMode { preview, live }

class Money {
  const Money({required this.cents, this.currency = 'USD'});

  final int cents;
  final String currency;

  String get formatted {
    final symbol = switch (currency.toUpperCase()) {
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      _ => '$currency ',
    };
    final amount = cents / 100;
    final decimals = cents % 100 == 0 ? 0 : 2;
    return '$symbol${amount.toStringAsFixed(decimals)}';
  }
}

class BillingPlan {
  const BillingPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.cadence,
    required this.features,
    this.recommended = false,
  });

  final String id;
  final String name;
  final String description;
  final Money price;
  final BillingCadence cadence;
  final List<String> features;
  final bool recommended;

  String get cadenceLabel => switch (cadence) {
    BillingCadence.monthly => 'month',
    BillingCadence.yearly => 'year',
  };
}

class BillingSubscription {
  const BillingSubscription({
    required this.status,
    required this.planName,
    this.planId,
    this.customerEmail,
    this.renewsAt,
    this.cancelAtPeriodEnd = false,
  });

  const BillingSubscription.free()
    : this(status: SubscriptionStatus.free, planName: 'Voice Local');

  final SubscriptionStatus status;
  final String planName;
  final String? planId;
  final String? customerEmail;
  final DateTime? renewsAt;
  final bool cancelAtPeriodEnd;

  bool get isPaid => switch (status) {
    SubscriptionStatus.trialing ||
    SubscriptionStatus.active ||
    SubscriptionStatus.pastDue => true,
    SubscriptionStatus.free || SubscriptionStatus.canceled => false,
  };

  String get statusLabel => switch (status) {
    SubscriptionStatus.free => 'Free',
    SubscriptionStatus.trialing => 'Trial',
    SubscriptionStatus.active => 'Active',
    SubscriptionStatus.pastDue => 'Payment due',
    SubscriptionStatus.canceled => 'Canceled',
  };
}

class BillingInvoice {
  const BillingInvoice({
    required this.id,
    required this.number,
    required this.amount,
    required this.status,
    required this.issuedAt,
    this.downloadUrl,
  });

  final String id;
  final String number;
  final Money amount;
  final InvoiceStatus status;
  final DateTime issuedAt;
  final Uri? downloadUrl;

  String get statusLabel => switch (status) {
    InvoiceStatus.paid => 'Paid',
    InvoiceStatus.open => 'Open',
    InvoiceStatus.voided => 'Void',
    InvoiceStatus.refunded => 'Refunded',
  };
}

class BillingSnapshot {
  const BillingSnapshot({
    required this.integrationMode,
    required this.plans,
    required this.subscription,
    required this.invoices,
    this.cloudMinutesUsed = 0,
    this.cloudMinutesIncluded = 0,
  });

  final BillingIntegrationMode integrationMode;
  final List<BillingPlan> plans;
  final BillingSubscription subscription;
  final List<BillingInvoice> invoices;
  final int cloudMinutesUsed;
  final int cloudMinutesIncluded;
}
