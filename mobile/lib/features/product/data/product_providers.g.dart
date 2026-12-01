// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The product behind a product route (needs a session, like the website).
/// A signed-in customer's view is recorded in the browsing history, fire and
/// forget, as the website does after the page opens.

@ProviderFor(productDetail)
final productDetailProvider = ProductDetailFamily._();

/// The product behind a product route (needs a session, like the website).
/// A signed-in customer's view is recorded in the browsing history, fire and
/// forget, as the website does after the page opens.

final class ProductDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductDetail>,
          ProductDetail,
          FutureOr<ProductDetail>
        >
    with $FutureModifier<ProductDetail>, $FutureProvider<ProductDetail> {
  /// The product behind a product route (needs a session, like the website).
  /// A signed-in customer's view is recorded in the browsing history, fire and
  /// forget, as the website does after the page opens.
  ProductDetailProvider._({
    required ProductDetailFamily super.from,
    required ProductRequest super.argument,
  }) : super(
         retry: noRetry,
         name: r'productDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productDetailHash();

  @override
  String toString() {
    return r'productDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ProductDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductDetail> create(Ref ref) {
    final argument = this.argument as ProductRequest;
    return productDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productDetailHash() => r'd2dcd3f6889f7db7843c8677110c7cd0a22f5298';

/// The product behind a product route (needs a session, like the website).
/// A signed-in customer's view is recorded in the browsing history, fire and
/// forget, as the website does after the page opens.

final class ProductDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ProductDetail>, ProductRequest> {
  ProductDetailFamily._()
    : super(
        retry: noRetry,
        name: r'productDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The product behind a product route (needs a session, like the website).
  /// A signed-in customer's view is recorded in the browsing history, fire and
  /// forget, as the website does after the page opens.

  ProductDetailProvider call(ProductRequest request) =>
      ProductDetailProvider._(argument: request, from: this);

  @override
  String toString() => r'productDetailProvider';
}

/// The SKU sheet's choice for one product, kept while the page is open so
/// reopening the sheet keeps it (the website keeps the selector mounted).

@ProviderFor(SkuSelectionState)
final skuSelectionStateProvider = SkuSelectionStateFamily._();

/// The SKU sheet's choice for one product, kept while the page is open so
/// reopening the sheet keeps it (the website keeps the selector mounted).
final class SkuSelectionStateProvider
    extends $NotifierProvider<SkuSelectionState, SkuSelection> {
  /// The SKU sheet's choice for one product, kept while the page is open so
  /// reopening the sheet keeps it (the website keeps the selector mounted).
  SkuSelectionStateProvider._({
    required SkuSelectionStateFamily super.from,
    required ProductRequest super.argument,
  }) : super(
         retry: null,
         name: r'skuSelectionStateProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$skuSelectionStateHash();

  @override
  String toString() {
    return r'skuSelectionStateProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SkuSelectionState create() => SkuSelectionState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SkuSelection value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SkuSelection>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SkuSelectionStateProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$skuSelectionStateHash() => r'd4dd6baa8b6ec5d63280abd6e3ede22249f9c30e';

/// The SKU sheet's choice for one product, kept while the page is open so
/// reopening the sheet keeps it (the website keeps the selector mounted).

final class SkuSelectionStateFamily extends $Family
    with
        $ClassFamilyOverride<
          SkuSelectionState,
          SkuSelection,
          SkuSelection,
          SkuSelection,
          ProductRequest
        > {
  SkuSelectionStateFamily._()
    : super(
        retry: null,
        name: r'skuSelectionStateProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The SKU sheet's choice for one product, kept while the page is open so
  /// reopening the sheet keeps it (the website keeps the selector mounted).

  SkuSelectionStateProvider call(ProductRequest request) =>
      SkuSelectionStateProvider._(argument: request, from: this);

  @override
  String toString() => r'skuSelectionStateProvider';
}

/// The SKU sheet's choice for one product, kept while the page is open so
/// reopening the sheet keeps it (the website keeps the selector mounted).

abstract class _$SkuSelectionState extends $Notifier<SkuSelection> {
  late final _$args = ref.$arg as ProductRequest;
  ProductRequest get request => _$args;

  SkuSelection build(ProductRequest request);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SkuSelection, SkuSelection>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SkuSelection, SkuSelection>,
              SkuSelection,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Display-only CNY product amount and domestic freight for [line], after a
/// 400 ms pause (the website debounces the same way). Null when the preview
/// fails or has no amounts; the UI shows `-`.

@ProviderFor(productQuote)
final productQuoteProvider = ProductQuoteFamily._();

/// Display-only CNY product amount and domestic freight for [line], after a
/// 400 ms pause (the website debounces the same way). Null when the preview
/// fails or has no amounts; the UI shows `-`.

final class ProductQuoteProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductQuote?>,
          ProductQuote?,
          FutureOr<ProductQuote?>
        >
    with $FutureModifier<ProductQuote?>, $FutureProvider<ProductQuote?> {
  /// Display-only CNY product amount and domestic freight for [line], after a
  /// 400 ms pause (the website debounces the same way). Null when the preview
  /// fails or has no amounts; the UI shows `-`.
  ProductQuoteProvider._({
    required ProductQuoteFamily super.from,
    required QuoteLine super.argument,
  }) : super(
         retry: null,
         name: r'productQuoteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productQuoteHash();

  @override
  String toString() {
    return r'productQuoteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ProductQuote?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductQuote?> create(Ref ref) {
    final argument = this.argument as QuoteLine;
    return productQuote(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductQuoteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productQuoteHash() => r'4ce702b2ef25f81d426e65e4778a41414885bb87';

/// Display-only CNY product amount and domestic freight for [line], after a
/// 400 ms pause (the website debounces the same way). Null when the preview
/// fails or has no amounts; the UI shows `-`.

final class ProductQuoteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ProductQuote?>, QuoteLine> {
  ProductQuoteFamily._()
    : super(
        retry: null,
        name: r'productQuoteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Display-only CNY product amount and domestic freight for [line], after a
  /// 400 ms pause (the website debounces the same way). Null when the preview
  /// fails or has no amounts; the UI shows `-`.

  ProductQuoteProvider call(QuoteLine line) =>
      ProductQuoteProvider._(argument: line, from: this);

  @override
  String toString() => r'productQuoteProvider';
}

/// Name of the receiving warehouse for the "Your Address" row; empty when none.

@ProviderFor(productWarehouseName)
final productWarehouseNameProvider = ProductWarehouseNameProvider._();

/// Name of the receiving warehouse for the "Your Address" row; empty when none.

final class ProductWarehouseNameProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// Name of the receiving warehouse for the "Your Address" row; empty when none.
  ProductWarehouseNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productWarehouseNameProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productWarehouseNameHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return productWarehouseName(ref);
  }
}

String _$productWarehouseNameHash() =>
    r'0ae1363d58ae5140baa46f5c28f82a70a42a9106';

/// Whether the "I agree 'Purchase Notice'" box is ticked; remembered on the
/// device like the website's localStorage flag.

@ProviderFor(PurchaseNoticeAgreed)
final purchaseNoticeAgreedProvider = PurchaseNoticeAgreedProvider._();

/// Whether the "I agree 'Purchase Notice'" box is ticked; remembered on the
/// device like the website's localStorage flag.
final class PurchaseNoticeAgreedProvider
    extends $NotifierProvider<PurchaseNoticeAgreed, bool> {
  /// Whether the "I agree 'Purchase Notice'" box is ticked; remembered on the
  /// device like the website's localStorage flag.
  PurchaseNoticeAgreedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'purchaseNoticeAgreedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$purchaseNoticeAgreedHash();

  @$internal
  @override
  PurchaseNoticeAgreed create() => PurchaseNoticeAgreed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$purchaseNoticeAgreedHash() =>
    r'2317ba9f1af8b048a8a4cda5774e57ab9b2d2c00';

/// Whether the "I agree 'Purchase Notice'" box is ticked; remembered on the
/// device like the website's localStorage flag.

abstract class _$PurchaseNoticeAgreed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
