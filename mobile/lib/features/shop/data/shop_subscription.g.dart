// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shop_subscription.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
/// `useProcurementShopSubscription`. Reads the status once (taps are ignored
/// until then), then updates at once and goes back if the request fails.
/// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.

@ProviderFor(ShopSubscription)
final shopSubscriptionProvider = ShopSubscriptionFamily._();

/// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
/// `useProcurementShopSubscription`. Reads the status once (taps are ignored
/// until then), then updates at once and goes back if the request fails.
/// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.
final class ShopSubscriptionProvider
    extends $NotifierProvider<ShopSubscription, FavoriteState> {
  /// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
  /// `useProcurementShopSubscription`. Reads the status once (taps are ignored
  /// until then), then updates at once and goes back if the request fails.
  /// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.
  ShopSubscriptionProvider._({
    required ShopSubscriptionFamily super.from,
    required ShopKey super.argument,
  }) : super(
         retry: null,
         name: r'shopSubscriptionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopSubscriptionHash();

  @override
  String toString() {
    return r'shopSubscriptionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ShopSubscription create() => ShopSubscription();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FavoriteState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FavoriteState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ShopSubscriptionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopSubscriptionHash() => r'ce15e1d889215347f1952e7409b8bf0ec37a0286';

/// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
/// `useProcurementShopSubscription`. Reads the status once (taps are ignored
/// until then), then updates at once and goes back if the request fails.
/// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.

final class ShopSubscriptionFamily extends $Family
    with
        $ClassFamilyOverride<
          ShopSubscription,
          FavoriteState,
          FavoriteState,
          FavoriteState,
          ShopKey
        > {
  ShopSubscriptionFamily._()
    : super(
        retry: null,
        name: r'shopSubscriptionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
  /// `useProcurementShopSubscription`. Reads the status once (taps are ignored
  /// until then), then updates at once and goes back if the request fails.
  /// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.

  ShopSubscriptionProvider call(ShopKey key) =>
      ShopSubscriptionProvider._(argument: key, from: this);

  @override
  String toString() => r'shopSubscriptionProvider';
}

/// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
/// `useProcurementShopSubscription`. Reads the status once (taps are ignored
/// until then), then updates at once and goes back if the request fails.
/// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.

abstract class _$ShopSubscription extends $Notifier<FavoriteState> {
  late final _$args = ref.$arg as ShopKey;
  ShopKey get key => _$args;

  FavoriteState build(ShopKey key);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FavoriteState, FavoriteState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FavoriteState, FavoriteState>,
              FavoriteState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
