import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/wallet/data/wallet_transaction_display.dart';

import '../../support/test_app.dart';

void main() {
  test('maps storefront type values and keeps unknown types visible', () {
    loadL10n('en');
    const cases = {
      'TOP_UP': (WalletTransactionKind.topUp, 'Recharge'),
      'REFUND': (WalletTransactionKind.refund, 'Refund'),
      'PURCHASE_PAYMENT': (WalletTransactionKind.purchase, 'Purchase Order'),
      'SHIPMENT_PAYMENT': (WalletTransactionKind.shipment, 'Parcel'),
      'OTHER': (WalletTransactionKind.other, 'OTHER'),
    };
    for (final MapEntry(:key, value: (expectedKind, expectedLabel))
        in cases.entries) {
      final kind = WalletTransactionKind.fromType(key);
      expect(kind, expectedKind);
      expect(kind.label(key), expectedLabel);
    }
  });

  test('formats signed minor units in the supplied currency', () {
    expect(formatWalletTransactionAmount(5000, 'USD'), '+USD 50.00');
    expect(formatWalletTransactionAmount(-2340, 'CAD'), 'CAD -23.40');
    expect(formatWalletTransactionAmount(0, 'EUR'), 'EUR 0.00');
    expect(formatWalletTransactionAmount(5, 'JPY'), '+JPY 0.05');
  });
}
