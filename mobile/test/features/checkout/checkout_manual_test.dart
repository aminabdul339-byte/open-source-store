import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/fill_buy/data/manual_order.dart';

ManualOrderForm _form({String remark = ''}) => ManualOrderForm(
  id: 'm-1',
  sourcePlatform: 'jd',
  sellerName: 'JD Store',
  domesticShippingCents: 800,
  remark: remark,
  items: const [
    ManualOrderItem(
      productUrl: 'https://item.jd.com/1.html',
      name: 'Earbuds',
      specification: 'color: white',
      unitPriceCents: 19900,
      quantity: 2,
    ),
  ],
);

void main() {
  test('a manual draft is keyed by the form ID with declared CNY amounts', () {
    final draft = CheckoutDraft.manual(_form());
    expect(draft.id, 'm-1');
    expect(draft.source, '/fill-and-buy');
    expect(draft.grouped, isFalse);
    expect(draft.quote.expiresAt, isNull);
    expect(draft.quote.currency, 'CNY');
    expect(draft.quote.totalCents, 39800 + 800);
    final shop = draft.quote.shops.single;
    expect(shop.name, 'JD Store');
    expect(shop.amounts.serviceCents, isNull);
    final line = shop.lines.single;
    expect(line.title, 'Earbuds');
    expect(line.item?.externalUrl, 'https://item.jd.com/1.html');
    expect(draft.quote.unitPrice(line), 'CNY 199.00');
  });

  test('the order remark of a single line shows as its note and is edited', () {
    final draft = CheckoutDraft.manual(_form(remark: 'gift'));
    final line = draft.quote.shops.single.lines.single;
    expect(draft.remarks[line]?.text, 'gift');
    draft.saveManualNote(line, (text: ' wrap it ', photoIds: const []));
    expect(draft.manual!.remark, 'wrap it');
    expect(draft.manual!.items.single.remark, '');
  });

  test('a note without an order remark is the line\'s own remark', () {
    final draft = CheckoutDraft.manual(_form());
    final line = draft.quote.shops.single.lines.single;
    expect(draft.remarks, isEmpty);
    draft.saveManualNote(line, (text: 'black', photoIds: const []));
    expect(draft.manual!.items.single.remark, 'black');
    expect(draft.manual!.remark, '');
  });
}
