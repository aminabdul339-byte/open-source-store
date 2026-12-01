import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/me/data/me_entries.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_data.dart';
import 'package:jiyun_app_client/gen/payments/models/payment_options.dart';

void main() {
  test(
    'top-up query preserves minor units and drops trailing decimal zeroes',
    () {
      for (final (minor, query) in [
        (5000, '50'),
        (50, '0.5'),
        (7, '0.07'),
        (1234, '12.34'),
        (9007199254740991, '90071992547409.91'),
      ]) {
        expect(topUpAmountQuery(minor), query);
        expect(parseTopUpAmount(query), minor);
      }
    },
  );

  test('both server amount limits are inclusive', () {
    const options = PaymentOptions(
      currency: 'USD',
      stripe: true,
      publishableKey: null,
      cardTopup: true,
      bank: false,
      bankAccounts: [],
      bankDetails: null,
      minTopupFen: 100,
      maxTopupFen: 5000,
    );
    expect(isTopUpAmountAllowed(99, options), isFalse);
    expect(isTopUpAmountAllowed(100, options), isTrue);
    expect(isTopUpAmountAllowed(5000, options), isTrue);
    expect(isTopUpAmountAllowed(5001, options), isFalse);
  });

  test('proof type, filename and size match the storefront restrictions', () {
    const maxBytes = maxTransferProofMb * 1024 * 1024;
    expect(transferProofMimeType('receipt.JPG', null), 'image/jpeg');
    expect(transferProofMimeType('receipt.Jpeg', null), 'image/jpeg');
    expect(transferProofMimeType('receipt.PNG', null), 'image/png');
    expect(transferProofMimeType('receipt.heic', null), isNull);
    expect(transferProofMimeType('receipt', 'image/png'), 'image/png');
    expect(transferProofMimeType('receipt.png', 'image/webp'), 'image/webp');
    expect(validateTransferProof('receipt.png', 'image/png', maxBytes), isNull);
    expect(
      validateTransferProof('receipt.png', 'image/png', maxBytes + 1),
      TransferProofError.size,
    );
    expect(
      validateTransferProof('receipt,1.png', 'image/png', 10),
      TransferProofError.filename,
    );
    expect(
      validateTransferProof('receipt.webp', 'image/webp', 10),
      TransferProofError.format,
    );
  });
}
