import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';

import 'checkout_test_support.dart';

void main() {
  test('unit price is derived for display from the quoted line amount', () {
    final quote = checkoutQuote();
    expect(quote.unitPrice(quote.shops.single.lines.single), 'USD 12.46');
    expect(quote.format(quote.totalCents), 'USD 28.91');
  });

  test('quote metadata matches SKU plus title, then unique SKU or title', () {
    final first = checkoutLine(1).item!;
    final second = checkoutLine(2).item!;
    final duplicateSku = (
      title: second.title,
      sku: first.sku,
      spec: second.spec,
      image: second.image,
      productId: second.productId,
      externalUrl: second.externalUrl,
    );
    expect(
      checkoutItemForLine([first, duplicateSku], first.sku, first.title),
      first,
    );
    expect(
      checkoutItemForLine([first, second], first.sku, 'Different translation'),
      first,
    );
    expect(
      checkoutItemForLine([first, second], 'another sku', second.title),
      second,
    );
    expect(checkoutItemForLine([first, second], 'unknown', 'unknown'), isNull);
  });

  test('purchase remarks trim, filter upload IDs, and limit each line', () {
    final line = checkoutLine();
    final draft = checkoutDraft(
      grouped: false,
      quote: checkoutQuote(lines: [line]),
    );
    expect(purchaseOrderRemarkItems(draft), isEmpty);
    draft.remarks[line] = (
      text: '  ${'A' * 1001}  ',
      photoIds: ['invalid', for (var i = 0; i < 7; i++) photoId(i)],
    );
    final item = purchaseOrderRemarkItems(draft)!.single;
    expect(item.remark, 'A' * 1000);
    expect(item.attachmentUploadIds, [for (var i = 0; i < 5; i++) photoId(i)]);
    expect(item.productId, 'product-1');
    expect(item.skuId, 'sku-1');
  });

  test('purchase remarks accept 20 photos and reject 21', () {
    final lines = [for (var i = 0; i < 5; i++) checkoutLine(i)];
    final draft = checkoutDraft(
      grouped: false,
      quote: checkoutQuote(lines: lines),
    );
    for (final (index, line) in lines.take(4).indexed) {
      draft.remarks[line] = (
        text: '',
        photoIds: [for (var i = 0; i < 5; i++) photoId(index * 5 + i)],
      );
    }
    expect(purchaseOrderRemarkItems(draft), hasLength(4));
    draft.remarks[lines.last] = (text: '', photoIds: [photoId(20)]);
    expect(purchaseOrderRemarkItems(draft), isNull);
  });
  test('cart remarks skip manual lines and count photos per shop', () {
    final line = checkoutLine(1, 'entry-1');
    final manual = checkoutLine(2);
    final otherLines = [
      for (var i = 3; i <= 6; i++) checkoutLine(i, 'entry-$i'),
    ];
    final base = checkoutQuote(lines: [line, manual]);
    final quote = CheckoutQuote(
      id: base.id,
      expiresAt: base.expiresAt,
      currency: base.currency,
      totalCents: base.totalCents,
      shops: [
        ...base.shops,
        ...checkoutQuote(lines: otherLines).shops,
      ],
    );
    final draft = checkoutDraft(quote: quote);
    for (final item in quote.shops.expand((shop) => shop.lines)) {
      draft.remarks[item] = (
        text: '  A remark  ',
        photoIds: ['invalid', for (var i = 0; i < 6; i++) photoId(i)],
      );
    }
    final remarks = cartCheckoutRemarks(draft)!;
    expect(remarks.map((remark) => remark.id), [
      'entry-1',
      'entry-3',
      'entry-4',
      'entry-5',
      'entry-6',
    ]);
    expect(remarks.first.remark, 'A remark');
    expect(remarks.first.attachmentUploadIds, [
      for (var i = 0; i < 5; i++) photoId(i),
    ]);
  });
}
