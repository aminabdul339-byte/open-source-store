import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_navigation.dart';

void main() {
  test('the top-up routes carry the site\'s purchase / checkout query', () {
    expect(
      const TopUpMethodRoute(amount: '18.6', checkout: 'c-1').location,
      '/member-center/wallet/top-up?amount=18.6&checkout=c-1',
    );
    expect(
      const TopUpMethodRoute(amount: '5', purchase: 'o-1').location,
      '/member-center/wallet/top-up?amount=5&purchase=o-1',
    );
    expect(
      const BankTopUpRoute(
        amount: '5',
        bankAccountId: 'b',
        checkout: 'c-1',
      ).location,
      '/member-center/wallet/top-up/bank-transfer?amount=5&bank-account-id=b&checkout=c-1',
    );
    expect(
      const TopUpSubmittedRoute(checkout: 'c-1', $extra: 'USD 5.00').location,
      '/member-center/wallet/top-up/submitted?checkout=c-1',
    );
  });

  test('leaving a top-up goes back to where it started', () {
    expect(topUpOrigin(), const MeRoute().location);
    expect(topUpOrigin(purchase: '', checkout: ''), const MeRoute().location);
    expect(
      topUpOrigin(purchase: 'o-1'),
      const PurchasePaymentRoute(orderId: 'o-1').location,
    );
    expect(
      topUpOrigin(checkout: 'c-1'),
      const ShipmentCheckoutRoute(id: 'c-1').location,
    );
    // The site prefers the purchase order when both are given.
    expect(
      topUpOrigin(purchase: 'o-1', checkout: 'c-1'),
      const PurchasePaymentRoute(orderId: 'o-1').location,
    );
  });
}
