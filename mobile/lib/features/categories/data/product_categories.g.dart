// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_categories.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// All visible categories, every level, in one call. Refetches when the app
/// language changes. A failure is shown by the screen with its own retry.

@ProviderFor(productCategories)
final productCategoriesProvider = ProductCategoriesProvider._();

/// All visible categories, every level, in one call. Refetches when the app
/// language changes. A failure is shown by the screen with its own retry.

final class ProductCategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductCategory>>,
          List<ProductCategory>,
          FutureOr<List<ProductCategory>>
        >
    with
        $FutureModifier<List<ProductCategory>>,
        $FutureProvider<List<ProductCategory>> {
  /// All visible categories, every level, in one call. Refetches when the app
  /// language changes. A failure is shown by the screen with its own retry.
  ProductCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'productCategoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productCategoriesHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductCategory>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductCategory>> create(Ref ref) {
    return productCategories(ref);
  }
}

String _$productCategoriesHash() => r'4358d598ffcd4fa8475f715c57a821c3a59018e3';
