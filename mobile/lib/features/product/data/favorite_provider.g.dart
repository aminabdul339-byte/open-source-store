// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorite_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
/// /api/favorites/{id}`): the heart updates at once and goes back if the
/// request fails.

@ProviderFor(ProductFavorite)
final productFavoriteProvider = ProductFavoriteFamily._();

/// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
/// /api/favorites/{id}`): the heart updates at once and goes back if the
/// request fails.
final class ProductFavoriteProvider
    extends $NotifierProvider<ProductFavorite, FavoriteState> {
  /// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
  /// /api/favorites/{id}`): the heart updates at once and goes back if the
  /// request fails.
  ProductFavoriteProvider._({
    required ProductFavoriteFamily super.from,
    required FavoriteKey super.argument,
  }) : super(
         retry: null,
         name: r'productFavoriteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productFavoriteHash();

  @override
  String toString() {
    return r'productFavoriteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProductFavorite create() => ProductFavorite();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FavoriteState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FavoriteState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProductFavoriteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productFavoriteHash() => r'75f67a1984be1da152ba9e2b99974d2706ec85ee';

/// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
/// /api/favorites/{id}`): the heart updates at once and goes back if the
/// request fails.

final class ProductFavoriteFamily extends $Family
    with
        $ClassFamilyOverride<
          ProductFavorite,
          FavoriteState,
          FavoriteState,
          FavoriteState,
          FavoriteKey
        > {
  ProductFavoriteFamily._()
    : super(
        retry: null,
        name: r'productFavoriteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
  /// /api/favorites/{id}`): the heart updates at once and goes back if the
  /// request fails.

  ProductFavoriteProvider call(FavoriteKey key) =>
      ProductFavoriteProvider._(argument: key, from: this);

  @override
  String toString() => r'productFavoriteProvider';
}

/// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
/// /api/favorites/{id}`): the heart updates at once and goes back if the
/// request fails.

abstract class _$ProductFavorite extends $Notifier<FavoriteState> {
  late final _$args = ref.$arg as FavoriteKey;
  FavoriteKey get key => _$args;

  FavoriteState build(FavoriteKey key);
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
