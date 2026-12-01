// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shop_products.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Paged products of one shop and in-shop keyword (infinite scroll; the
/// website's "See More" button is replaced by loading the next page on
/// scroll). Same state shape and rules as the search results: the first build
/// is empty with `hasNextPage` true so the grid asks for page 1.

@ProviderFor(ShopProducts)
final shopProductsProvider = ShopProductsFamily._();

/// Paged products of one shop and in-shop keyword (infinite scroll; the
/// website's "See More" button is replaced by loading the next page on
/// scroll). Same state shape and rules as the search results: the first build
/// is empty with `hasNextPage` true so the grid asks for page 1.
final class ShopProductsProvider
    extends $NotifierProvider<ShopProducts, PagingState<int, SearchProduct>> {
  /// Paged products of one shop and in-shop keyword (infinite scroll; the
  /// website's "See More" button is replaced by loading the next page on
  /// scroll). Same state shape and rules as the search results: the first build
  /// is empty with `hasNextPage` true so the grid asks for page 1.
  ShopProductsProvider._({
    required ShopProductsFamily super.from,
    required ShopQuery super.argument,
  }) : super(
         retry: null,
         name: r'shopProductsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopProductsHash();

  @override
  String toString() {
    return r'shopProductsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ShopProducts create() => ShopProducts();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PagingState<int, SearchProduct> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PagingState<int, SearchProduct>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ShopProductsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopProductsHash() => r'f1f6634bf2466f2fd05aeb762aafe00598c6f580';

/// Paged products of one shop and in-shop keyword (infinite scroll; the
/// website's "See More" button is replaced by loading the next page on
/// scroll). Same state shape and rules as the search results: the first build
/// is empty with `hasNextPage` true so the grid asks for page 1.

final class ShopProductsFamily extends $Family
    with
        $ClassFamilyOverride<
          ShopProducts,
          PagingState<int, SearchProduct>,
          PagingState<int, SearchProduct>,
          PagingState<int, SearchProduct>,
          ShopQuery
        > {
  ShopProductsFamily._()
    : super(
        retry: null,
        name: r'shopProductsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Paged products of one shop and in-shop keyword (infinite scroll; the
  /// website's "See More" button is replaced by loading the next page on
  /// scroll). Same state shape and rules as the search results: the first build
  /// is empty with `hasNextPage` true so the grid asks for page 1.

  ShopProductsProvider call(ShopQuery query) =>
      ShopProductsProvider._(argument: query, from: this);

  @override
  String toString() => r'shopProductsProvider';
}

/// Paged products of one shop and in-shop keyword (infinite scroll; the
/// website's "See More" button is replaced by loading the next page on
/// scroll). Same state shape and rules as the search results: the first build
/// is empty with `hasNextPage` true so the grid asks for page 1.

abstract class _$ShopProducts
    extends $Notifier<PagingState<int, SearchProduct>> {
  late final _$args = ref.$arg as ShopQuery;
  ShopQuery get query => _$args;

  PagingState<int, SearchProduct> build(ShopQuery query);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              PagingState<int, SearchProduct>,
              PagingState<int, SearchProduct>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                PagingState<int, SearchProduct>,
                PagingState<int, SearchProduct>
              >,
              PagingState<int, SearchProduct>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
