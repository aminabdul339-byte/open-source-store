import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/api/temporary_image.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/api.dart';
import '../../cart/data/cart_models.dart';
import '../../product/data/product_detail.dart';
import '../../product/data/product_repository.dart';
import 'checkout_draft.dart';

part 'checkout_repository.g.dart';

class CheckoutRepository {
  const CheckoutRepository(this._api);

  final Api _api;

  Future<CheckoutQuote> previewCart(List<CartEntry> entries) async {
    final response = await guardApi(
      () => _api.cart.previewCart(
        body: PreviewCartRequest(
          items: [
            for (final entry in entries)
              PreviewCartRequestItemsItem(
                id: entry.id,
                version: entry.version,
                type: entry is ManualEntry
                    ? PreviewCartRequestItemsItemType.manual
                    : PreviewCartRequestItemsItemType.standard,
              ),
          ],
        ),
      ),
    );
    final data = response.data;
    final byId = {for (final entry in entries) entry.id: entry};
    return CheckoutQuote(
      id: data.id,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(data.expiresAt),
      currency: data.currency,
      totalCents: data.totalCents,
      shops: [for (final group in data.groups) _cartShop(group, byId)],
    );
  }

  CheckoutShop _cartShop(
    PreviewCartResponse200DataGroupsItem group,
    Map<String, CartEntry> byId,
  ) {
    final quote = group.quote;
    final standard =
        group.type == PreviewCartResponse200DataGroupsItemType.standard;
    final items = [
      for (final selected in group.items) ..._cartItems(byId[selected.id]!),
    ];
    return (
      key: group.key,
      name: group.shop.name,
      platform: group.platform,
      amounts: (
        goodsCents: quote.goodsCents,
        shippingCents: quote.shippingCents,
        serviceCents: quote.serviceCents,
        totalCents: quote.totalCents,
      ),
      lines: [
        for (final (index, line) in quote.lines.indexed)
          CheckoutLine(
            title: line.name,
            sku: line.sku,
            quantity: line.quantity,
            goodsCents: line.goodsCents,
            item: checkoutItemForLine(items, line.sku, line.name),
            // The preview preserves selection order within each standard group.
            cartEntryId: standard ? group.items[index].id : null,
          ),
      ],
    );
  }

  List<CheckoutItem> _cartItems(CartEntry entry) => switch (entry) {
    StandardEntry() => [
      (
        title: entry.title,
        sku: entry.skuId,
        spec: _variantLabel(entry.specs, entry.skuId),
        image: entry.imageUrl,
        productId: entry.productId,
        externalUrl: null,
      ),
    ],
    ManualEntry() => [
      for (final (index, line) in entry.lines.indexed)
        (
          title: line.name,
          sku: index.toString(),
          spec: line.specification,
          image: line.imageUrl,
          productId: null,
          externalUrl: line.productUrl,
        ),
    ],
  };

  Future<CheckoutQuote> previewProduct(
    ProductDetail product,
    String skuId,
    int quantity,
  ) async {
    final data = await previewProductOrder(
      _api,
      channel: product.channel,
      productId: product.id,
      skuId: skuId,
      quantity: quantity,
    );
    final variant = product.variants.firstWhere((sku) => sku.skuId == skuId);
    final CheckoutItem item = (
      title: product.title,
      sku: skuId,
      spec: _variantLabel(cartSpecAttributes(variant.attributes), skuId),
      image: variant.image ?? product.images.firstOrNull,
      productId: product.id,
      externalUrl: null,
    );
    return CheckoutQuote(
      id: data.id,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(data.expiresAt),
      currency: data.currency,
      totalCents: data.totalCents,
      shops: [
        (
          key: data.id,
          name: null,
          platform: product.channel,
          amounts: (
            goodsCents: data.goodsCents,
            shippingCents: data.shippingCents,
            serviceCents: data.serviceCents,
            totalCents: data.totalCents,
          ),
          lines: [
            for (final line in data.lines)
              CheckoutLine(
                title: line.name,
                sku: line.sku,
                quantity: line.quantity,
                goodsCents: line.goodsCents,
                item: item,
              ),
          ],
        ),
      ],
    );
  }

  Future<List<String>> submitCart(
    CheckoutDraft draft,
    List<CheckoutCartRequestRemarksItem> remarks,
  ) async {
    final response = await guardApi(
      () => _api.cart.checkoutCart(
        body: CheckoutCartRequest(
          id: draft.id,
          previewId: draft.quote.id,
          confirm: CheckoutCartRequestConfirm.true2,
          remarks: remarks,
        ),
      ),
    );
    return [for (final order in response.data.orders) order.id];
  }

  Future<String> submitProduct(
    CheckoutDraft draft,
    List<CreatePurchaseOrderRequestItemsItem> items,
  ) async {
    final response = await guardApi(
      () => _api.purchaseOrders.createPurchaseOrder(
        body: CreatePurchaseOrderRequest(
          id: draft.id,
          quoteId: draft.quote.id,
          items: items.isEmpty ? null : items,
        ),
      ),
    );
    return response.data.id;
  }

  /// `POST /api/purchase-orders/manual` (the site's
  /// `createProcurementManualOrder`): the order of a Fill & Buy form. The
  /// form's ID is the order's ID, so a retry returns the first result.
  Future<String> submitManual(CheckoutDraft draft) async {
    final form = draft.manual!;
    final response = await guardApi(
      () => _api.purchaseOrders.createManualPurchaseOrder(
        body: CreateManualPurchaseOrderRequest(
          id: form.id,
          sourcePlatform:
              CreateManualPurchaseOrderRequestSourcePlatform.fromJson(
                form.sourcePlatform,
              ),
          sellerName: form.sellerName,
          domesticShippingCents: form.domesticShippingCents,
          remark: form.remark,
          items: [
            for (final item in form.items)
              CreateManualPurchaseOrderRequestItemsItem(
                productUrl: item.productUrl,
                name: item.name,
                specification: item.specification,
                unitPriceCents: item.unitPriceCents,
                quantity: item.quantity,
                imageUrl: item.imageUrl,
                remark: item.remark,
              ),
          ],
        ),
      ),
    );
    return response.data.id;
  }

  /// Look up the result of an attempted creation before another POST.
  Future<List<String>?> recover(CheckoutDraft draft) async {
    try {
      if (draft.grouped) {
        final result = await guardApi(
          () => _api.cart.getCartCheckout(id: draft.id),
        );
        return [for (final order in result.data.orders) order.id];
      }
      final result = await guardApi(
        () => _api.purchaseOrders.getPurchaseOrder(id: draft.id),
      );
      return [result.data.id];
    } on ServerFailure catch (failure) {
      if (failure.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<String> uploadPhoto(Uint8List bytes) =>
      uploadTemporaryJpeg(_api, bytes, filename: 'remark.jpg');

  Future<Uint8List> readPhoto(String id) async => Uint8List.fromList(
    await guardApi(() => _api.uploads.readClientImage(id: id)),
  );
}

String _variantLabel(List<CartSpec> specs, String sku) => specs.isEmpty
    ? sku
    : specs.map((spec) => '${spec.label}: ${spec.value}').join(' / ');

@Riverpod(keepAlive: true)
CheckoutRepository checkoutRepository(Ref ref) =>
    CheckoutRepository(ref.watch(apiProvider));

@Riverpod(retry: noRetry)
Future<Uint8List> checkoutPhoto(Ref ref, String id) {
  ref.watch(sessionProvider);
  return ref.watch(checkoutRepositoryProvider).readPhoto(id);
}

@riverpod
Future<List<String>> Function() checkoutPhotoPicker(Ref ref) => () async {
  final files = await ImagePicker().pickMultiImage(requestFullMetadata: false);
  return [for (final file in files) file.path];
};
