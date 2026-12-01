import 'dart:typed_data';

import 'package:jiyun_app_client/features/cart/data/cart_models.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_repository.dart';
import 'package:jiyun_app_client/features/product/data/product_detail.dart';
import 'package:jiyun_app_client/gen/api.dart';

String photoId(int i) =>
    'tmp_20261127T140000000Z_12345678-1234-4234-8234-${i.toString().padLeft(12, '0')}.jpg';

CheckoutLine checkoutLine([int index = 1, String? cartEntryId]) => CheckoutLine(
  cartEntryId: cartEntryId,
  title: 'Quoted sneakers $index',
  sku: 'sku-$index',
  quantity: 2,
  goodsCents: 2491,
  item: (
    title: 'Sneakers $index',
    sku: 'sku-$index',
    spec: 'Size: EU 42',
    image: null,
    productId: 'product-$index',
    externalUrl: null,
  ),
);

CheckoutQuote checkoutQuote({DateTime? expiresAt, List<CheckoutLine>? lines}) =>
    CheckoutQuote(
      id: 'quote-1',
      expiresAt: expiresAt ?? DateTime.now().add(const Duration(minutes: 8)),
      currency: 'USD',
      totalCents: 2891,
      shops: [
        (
          key: 'shop-1',
          name: 'Fleet Runner Store',
          platform: 'taobao',
          amounts: (
            goodsCents: 2491,
            shippingCents: 100,
            serviceCents: 300,
            totalCents: 2891,
          ),
          lines: lines ?? [checkoutLine(1, 'cart-entry-1')],
        ),
      ],
    );

CheckoutDraft checkoutDraft({bool grouped = true, CheckoutQuote? quote}) =>
    CheckoutDraft(
      quote: quote ?? checkoutQuote(),
      source: '/cart',
      grouped: grouped,
    );

class FakeCheckoutRepository implements CheckoutRepository {
  CheckoutQuote? quote;
  Future<CheckoutQuote> Function()? cartPreview;
  Future<CheckoutQuote> Function()? productPreview;
  Future<List<String>?> Function()? recovery;
  Future<List<String>> Function()? cartSubmit;
  Future<String> Function()? productSubmit;
  final cartSelections = <List<CartEntry>>[];
  final productSelections =
      <({String id, String channel, String sku, int quantity})>[];
  final cartSubmissions = <String>[];
  final cartRemarks = <List<CheckoutCartRequestRemarksItem>>[];
  final productSubmissions =
      <({String id, List<CreatePurchaseOrderRequestItemsItem> items})>[];
  final recoveries = <String>[];
  final manualSubmissions = <CheckoutDraft>[];
  Future<String> Function()? manualSubmit;
  final uploads = <String>[];

  @override
  Future<CheckoutQuote> previewCart(List<CartEntry> entries) async {
    cartSelections.add(entries);
    return cartPreview == null
        ? quote ?? checkoutQuote()
        : await cartPreview!();
  }

  @override
  Future<CheckoutQuote> previewProduct(
    ProductDetail product,
    String skuId,
    int quantity,
  ) async {
    productSelections.add((
      id: product.id,
      channel: product.channel,
      sku: skuId,
      quantity: quantity,
    ));
    return productPreview == null
        ? quote ?? checkoutQuote()
        : await productPreview!();
  }

  @override
  Future<List<String>> submitCart(
    CheckoutDraft draft,
    List<CheckoutCartRequestRemarksItem> remarks,
  ) async {
    cartSubmissions.add(draft.id);
    cartRemarks.add(remarks);
    return cartSubmit == null ? ['order-1'] : await cartSubmit!();
  }

  @override
  Future<String> submitProduct(
    CheckoutDraft draft,
    List<CreatePurchaseOrderRequestItemsItem> items,
  ) async {
    productSubmissions.add((id: draft.id, items: items));
    return productSubmit == null ? 'product-order' : await productSubmit!();
  }

  @override
  Future<String> submitManual(CheckoutDraft draft) async {
    manualSubmissions.add(draft);
    return manualSubmit == null ? 'manual-order' : await manualSubmit!();
  }

  @override
  Future<List<String>?> recover(CheckoutDraft draft) async {
    recoveries.add(draft.id);
    return await recovery?.call();
  }

  @override
  Future<String> uploadPhoto(Uint8List bytes) async {
    final id = photoId(uploads.length);
    uploads.add(id);
    return id;
  }

  @override
  Future<Uint8List> readPhoto(String id) async => Uint8List(0);
}
