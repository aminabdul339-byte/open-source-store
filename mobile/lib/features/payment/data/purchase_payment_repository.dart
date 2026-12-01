import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/currency/money.dart';
import '../../../gen/api.dart';

part 'purchase_payment_repository.g.dart';

typedef PurchaseBill = ({
  String id,
  String status,
  String currency,
  int dueCents,
  int version,
});

typedef PurchasePaymentOrder = ({String stage, PurchaseBill? bill});

typedef CardPayment = ({
  String id,
  String status,
  String? url,
  String? sessionId,
});

String formatPaymentAmount(int minor, String currency) =>
    '$currency ${formatMinor(minor)}';

int walletShortfall(
  PurchaseBill bill,
  String walletCurrency,
  int balanceMinor,
) {
  if (bill.currency != walletCurrency) return bill.dueCents;
  return balanceMinor >= bill.dueCents ? 0 : bill.dueCents - balanceMinor;
}

/// The website only opens HTTPS payment URLs without credentials.
Uri? safePaymentUrl(String? value) {
  final url = value == null ? null : Uri.tryParse(value);
  return url != null &&
          url.scheme == 'https' &&
          url.host.isNotEmpty &&
          url.userInfo.isEmpty
      ? url
      : null;
}

class PurchasePaymentRepository {
  const PurchasePaymentRepository(this._api);

  final Api _api;

  Future<PurchasePaymentOrder> order(String orderId) async {
    final response = await guardApi(
      () => _api.purchaseOrders.getPurchaseOrder(id: orderId),
    );
    final data = response.data;
    final bill = data.bills.where((bill) => bill.status != 'void').firstOrNull;
    return (
      stage: data.stage.toJson(),
      bill: bill == null
          ? null
          : (
              id: bill.id,
              status: bill.status,
              currency: bill.currency,
              dueCents: bill.dueCents,
              version: bill.version,
            ),
    );
  }

  Future<bool> stripeEnabled() async {
    final response = await guardApi(() => _api.payments.getPaymentOptions());
    return response.data.stripe;
  }

  /// The server applies wallet payment atomically once per bill/payment phase.
  Future<bool> payWithWallet(String orderId, String billId) async {
    final response = await guardApi(
      () => _api.purchaseOrders.payPurchaseBill(
        id: orderId,
        body: const PayPurchaseBillRequest(
          confirm: PayPurchaseBillRequestConfirm.true2,
        ),
      ),
    );
    return response.data.bills.any(
      (bill) => bill.id == billId && bill.status == 'paid',
    );
  }

  Future<CardPayment> startStripe(
    String orderId,
    PurchaseBill bill,
    String attemptId,
  ) async {
    final response = await guardApi(
      () => _api.purchaseOrders.createPurchaseStripe(
        id: orderId,
        body: CreatePurchaseStripeRequest(
          id: attemptId,
          confirm: CreatePurchaseStripeRequestConfirm.true2,
          billVersion: bill.version,
          amountCents: bill.dueCents,
          // TODO(B6): pass app return links when they are available.
        ),
      ),
    );
    final data = response.data;
    return (
      id: data.paymentId,
      status: data.status.toJson(),
      url: data.url,
      sessionId: data.sessionId,
    );
  }

  Future<CardPayment?> latestStripe(String orderId) async {
    final response = await guardApi(
      () => _api.purchaseOrders.latestPurchaseStripe(id: orderId),
    );
    final data = response.data;
    return data == null
        ? null
        : (
            id: data.paymentId,
            status: data.status.toJson(),
            url: data.url,
            sessionId: data.sessionId,
          );
  }

  Future<CardPayment> stripeStatus(String orderId, String paymentId) async {
    final response = await guardApi(
      () => _api.purchaseOrders.getPurchaseStripe(
        id: orderId,
        paymentId: paymentId,
      ),
    );
    final data = response.data;
    return (
      id: data.paymentId,
      status: data.status.toJson(),
      url: data.url,
      sessionId: data.sessionId,
    );
  }

  Future<CardPayment> cancelStripe(String orderId, String paymentId) async {
    final response = await guardApi(
      () => _api.purchaseOrders.cancelPurchaseStripe(
        id: orderId,
        paymentId: paymentId,
        body: const CancelPurchaseStripeRequest(
          confirm: CancelPurchaseStripeRequestConfirm.true2,
        ),
      ),
    );
    final data = response.data;
    return (
      id: data.paymentId,
      status: data.status.toJson(),
      url: data.url,
      sessionId: data.sessionId,
    );
  }
}

@Riverpod(keepAlive: true)
PurchasePaymentRepository purchasePaymentRepository(Ref ref) =>
    PurchasePaymentRepository(ref.watch(apiProvider));
