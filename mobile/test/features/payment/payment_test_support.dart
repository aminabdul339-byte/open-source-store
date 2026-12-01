import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';

const testOrderId = 'purchase-order';
const testBill = (
  id: 'bill-1',
  status: 'issued',
  currency: 'USD',
  dueCents: 10636,
  version: 4,
);
const testOrder = (stage: 'awaiting_payment', bill: testBill);
const testPaidBill = (
  id: 'bill-1',
  status: 'paid',
  currency: 'USD',
  dueCents: 0,
  version: 5,
);
const testPaidOrder = (stage: 'awaiting_review', bill: testPaidBill);
const testCheckoutUrl = 'https://checkout.stripe.com/c/pay/session-example';

CardPayment testCard(String status, {String id = 'returned-payment-id'}) => (
  id: id,
  status: status,
  sessionId: 'stripe-session',
  url: status == 'pending' ? testCheckoutUrl : null,
);

class FakePaymentRepository implements PurchasePaymentRepository {
  bool stripeAvailable = true;
  Future<PurchasePaymentOrder> Function()? loadOrder;
  Future<bool> Function()? pay;
  Future<CardPayment> Function()? createCard;
  Future<CardPayment> Function()? poll;
  Future<CardPayment> Function()? cancelCard;
  CardPayment? latest;
  final orderReads = <String>[];
  final walletPayments = <({String order, String bill})>[];
  final stripeAttempts = <({String order, PurchaseBill bill, String key})>[];
  final statusReads = <({String order, String payment})>[];
  final cancellations = <({String order, String payment})>[];
  int optionReads = 0;
  int latestReads = 0;

  @override
  Future<PurchasePaymentOrder> order(String orderId) async {
    orderReads.add(orderId);
    return loadOrder == null ? testOrder : await loadOrder!();
  }

  @override
  Future<bool> stripeEnabled() async {
    optionReads++;
    return stripeAvailable;
  }

  @override
  Future<bool> payWithWallet(String orderId, String billId) async {
    walletPayments.add((order: orderId, bill: billId));
    return pay == null ? true : await pay!();
  }

  @override
  Future<CardPayment> startStripe(
    String orderId,
    PurchaseBill bill,
    String attemptId,
  ) async {
    stripeAttempts.add((order: orderId, bill: bill, key: attemptId));
    return createCard == null ? testCard('pending') : await createCard!();
  }

  @override
  Future<CardPayment?> latestStripe(String orderId) async {
    latestReads++;
    return latest;
  }

  @override
  Future<CardPayment> stripeStatus(String orderId, String paymentId) async {
    statusReads.add((order: orderId, payment: paymentId));
    return poll == null ? testCard('pending', id: paymentId) : await poll!();
  }

  @override
  Future<CardPayment> cancelStripe(String orderId, String paymentId) async {
    cancellations.add((order: orderId, payment: paymentId));
    return cancelCard == null
        ? testCard('expired', id: paymentId)
        : await cancelCard!();
  }
}
