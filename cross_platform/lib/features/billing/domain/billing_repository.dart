import 'package:voice/features/billing/domain/billing_models.dart';

abstract interface class BillingRepository {
  Future<BillingSnapshot> loadBilling();

  /// Returns a short-lived hosted checkout URL. Implementations must create
  /// dynamic Creem sessions on the Voice server; API keys never belong here.
  Future<Uri> createCheckout(String planId);

  /// Returns a short-lived, customer-specific Creem portal magic link.
  Future<Uri> createCustomerPortal();
}

class BillingSetupRequiredException implements Exception {
  const BillingSetupRequiredException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BillingRequestException implements Exception {
  const BillingRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}
