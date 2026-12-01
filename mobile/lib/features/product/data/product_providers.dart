import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/prefs/prefs.dart';
import '../../../core/session/session_provider.dart';
import 'product_detail.dart';
import 'product_repository.dart';
import 'product_request.dart';
import 'sku_catalog.dart';

part 'product_providers.g.dart';

/// The product behind a product route (needs a session, like the website).
/// A signed-in customer's view is recorded in the browsing history, fire and
/// forget, as the website does after the page opens.
@Riverpod(retry: noRetry)
Future<ProductDetail> productDetail(Ref ref, ProductRequest request) async {
  if (!request.supported) {
    throw const ProductUnavailable();
  }
  final repository = ref.watch(productRepositoryProvider);
  final product = await repository.fetch(request);
  if (ref.read(sessionProvider) is SignedIn && product.id.isNotEmpty) {
    unawaited(
      repository
          .recordView(product.channel, product.id)
          .then<void>((_) {}, onError: (_) {}),
    );
  }
  return product;
}

/// The route asks for something the API is never asked about (unknown
/// channel, empty id): the website's "unrecognized product" fallback.
class ProductUnavailable implements Exception {
  const ProductUnavailable();
}

/// Whether [error] means "this product cannot be shown", so the page opens
/// Fill & Buy instead. Like the website (`product/[...slug]/page.tsx`), any
/// answer from the API other than 401 counts: unsupported link, no such
/// product, upstream (HioBuy) failure. 401 is an [UnauthorizedFailure] and
/// goes to sign-in. Network / timeout failures keep the retry page: the
/// device is offline, and the manual order form could not be sent either.
bool isProductUnavailable(Object error) =>
    error is ProductUnavailable || error is ServerFailure;

/// The SKU sheet's choice for one product, kept while the page is open so
/// reopening the sheet keeps it (the website keeps the selector mounted).
@riverpod
class SkuSelectionState extends _$SkuSelectionState {
  @override
  SkuSelection build(ProductRequest request) {
    final product = ref.watch(productDetailProvider(request)).requireValue;
    return SkuSelection.initial(SkuCatalog.fromProduct(product));
  }

  void select(SkuGroup group, SkuOption option) =>
      state = state.select(group, option);

  void increment() => state = state.increment();

  void decrement() => state = state.decrement();
}

/// One line sent to the quote preview.
class QuoteLine {
  const QuoteLine({
    required this.channel,
    required this.productId,
    required this.skuId,
    required this.quantity,
  });

  final String channel;
  final String productId;
  final String skuId;
  final int quantity;

  @override
  bool operator ==(Object other) =>
      other is QuoteLine &&
      other.channel == channel &&
      other.productId == productId &&
      other.skuId == skuId &&
      other.quantity == quantity;

  @override
  int get hashCode => Object.hash(channel, productId, skuId, quantity);
}

/// The line the website previews: the chosen SKU and quantity, else the first
/// in-stock SKU at quantity 1 (for the "Shipping ... and up" figure).
QuoteLine? quoteLineFor(ProductDetail product, SkuSelection selection) {
  final sku = selection.sku;
  if (selection.canAdd && sku != null) {
    return QuoteLine(
      channel: product.channel,
      productId: product.id,
      skuId: sku.skuId,
      quantity: selection.quantity,
    );
  }
  final initial = product.variants.where((v) => v.inStock).firstOrNull;
  if (initial == null) return null;
  return QuoteLine(
    channel: product.channel,
    productId: product.id,
    skuId: initial.skuId,
    quantity: 1,
  );
}

/// Display-only CNY product amount and domestic freight for [line], after a
/// 400 ms pause (the website debounces the same way). Null when the preview
/// fails or has no amounts; the UI shows `-`.
@riverpod
Future<ProductQuote?> productQuote(Ref ref, QuoteLine line) async {
  var cancelled = false;
  final pause = Completer<void>();
  final timer = Timer(const Duration(milliseconds: 400), pause.complete);
  ref.onDispose(() {
    cancelled = true;
    timer.cancel();
  });
  await pause.future;
  if (cancelled) return null;
  try {
    return await ref
        .read(productRepositoryProvider)
        .quote(
          channel: line.channel,
          productId: line.productId,
          skuId: line.skuId,
          quantity: line.quantity,
        );
  } on ApiFailure {
    return null;
  }
}

/// Name of the receiving warehouse for the "Your Address" row; empty when none.
@riverpod
Future<String> productWarehouseName(Ref ref) async {
  if (ref.watch(sessionProvider) is! SignedIn) return '';
  try {
    return await ref.watch(productRepositoryProvider).warehouseName();
  } on ApiFailure {
    return '';
  }
}

/// Whether the "I agree 'Purchase Notice'" box is ticked; remembered on the
/// device like the website's localStorage flag.
@Riverpod(keepAlive: true)
class PurchaseNoticeAgreed extends _$PurchaseNoticeAgreed {
  @override
  bool build() =>
      ref.watch(prefsProvider).getBool(PrefKeys.purchaseNoticeAgreed) ?? false;

  Future<void> set({required bool agreed}) async {
    state = agreed;
    await ref
        .read(prefsProvider)
        .setBool(PrefKeys.purchaseNoticeAgreed, agreed);
  }
}
