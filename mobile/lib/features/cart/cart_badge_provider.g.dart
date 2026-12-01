// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_badge_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /api/cart/count` -> `total` (cart lines plus manual entries), the
/// number the website's cart badge shows. Zero while signed out. Pages that
/// change the cart call `ref.invalidate(cartItemCount)`.

@ProviderFor(cartItemCount)
final cartItemCountProvider = CartItemCountProvider._();

/// `GET /api/cart/count` -> `total` (cart lines plus manual entries), the
/// number the website's cart badge shows. Zero while signed out. Pages that
/// change the cart call `ref.invalidate(cartItemCount)`.

final class CartItemCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// `GET /api/cart/count` -> `total` (cart lines plus manual entries), the
  /// number the website's cart badge shows. Zero while signed out. Pages that
  /// change the cart call `ref.invalidate(cartItemCount)`.
  CartItemCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'cartItemCountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartItemCountHash();

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    return cartItemCount(ref);
  }
}

String _$cartItemCountHash() => r'4698bf207bcc7ae4d2ef7c63090037acafa39ef1';

/// Number of items in the cart for the tab-bar badge; null or 0 hides it. A
/// failed or pending count shows no badge.

@ProviderFor(cartBadgeCount)
final cartBadgeCountProvider = CartBadgeCountProvider._();

/// Number of items in the cart for the tab-bar badge; null or 0 hides it. A
/// failed or pending count shows no badge.

final class CartBadgeCountProvider extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// Number of items in the cart for the tab-bar badge; null or 0 hides it. A
  /// failed or pending count shows no badge.
  CartBadgeCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartBadgeCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartBadgeCountHash();

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    return cartBadgeCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$cartBadgeCountHash() => r'2ced4b5aa98464b03ab9015b47652a23ffa81162';
