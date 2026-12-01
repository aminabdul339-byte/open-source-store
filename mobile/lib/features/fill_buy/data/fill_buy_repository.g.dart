// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fill_buy_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(fillBuyRepository)
final fillBuyRepositoryProvider = FillBuyRepositoryProvider._();

final class FillBuyRepositoryProvider
    extends
        $FunctionalProvider<
          FillBuyRepository,
          FillBuyRepository,
          FillBuyRepository
        >
    with $Provider<FillBuyRepository> {
  FillBuyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fillBuyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fillBuyRepositoryHash();

  @$internal
  @override
  $ProviderElement<FillBuyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FillBuyRepository create(Ref ref) {
    return fillBuyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FillBuyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FillBuyRepository>(value),
    );
  }
}

String _$fillBuyRepositoryHash() => r'5e0f734e156628774d1249d436cd39d44603acdb';

/// Picks the product image from the gallery; the file path, or null when the
/// customer cancels. A provider so tests can answer without the plugin.

@ProviderFor(fillBuyImagePicker)
final fillBuyImagePickerProvider = FillBuyImagePickerProvider._();

/// Picks the product image from the gallery; the file path, or null when the
/// customer cancels. A provider so tests can answer without the plugin.

final class FillBuyImagePickerProvider
    extends
        $FunctionalProvider<
          Future<String?> Function(),
          Future<String?> Function(),
          Future<String?> Function()
        >
    with $Provider<Future<String?> Function()> {
  /// Picks the product image from the gallery; the file path, or null when the
  /// customer cancels. A provider so tests can answer without the plugin.
  FillBuyImagePickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fillBuyImagePickerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fillBuyImagePickerHash();

  @$internal
  @override
  $ProviderElement<Future<String?> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<String?> Function() create(Ref ref) {
    return fillBuyImagePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<String?> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<String?> Function()>(value),
    );
  }
}

String _$fillBuyImagePickerHash() =>
    r'c7cd97ca17e98dcaf364a9638d21d9b0e13572f9';
