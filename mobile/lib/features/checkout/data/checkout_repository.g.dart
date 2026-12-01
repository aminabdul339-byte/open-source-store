// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'checkout_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(checkoutRepository)
final checkoutRepositoryProvider = CheckoutRepositoryProvider._();

final class CheckoutRepositoryProvider
    extends
        $FunctionalProvider<
          CheckoutRepository,
          CheckoutRepository,
          CheckoutRepository
        >
    with $Provider<CheckoutRepository> {
  CheckoutRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutRepositoryHash();

  @$internal
  @override
  $ProviderElement<CheckoutRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CheckoutRepository create(Ref ref) {
    return checkoutRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckoutRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckoutRepository>(value),
    );
  }
}

String _$checkoutRepositoryHash() =>
    r'1752fb28e3a531b787cd94d572f50a8c315ce3e8';

@ProviderFor(checkoutPhoto)
final checkoutPhotoProvider = CheckoutPhotoFamily._();

final class CheckoutPhotoProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List>,
          Uint8List,
          FutureOr<Uint8List>
        >
    with $FutureModifier<Uint8List>, $FutureProvider<Uint8List> {
  CheckoutPhotoProvider._({
    required CheckoutPhotoFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'checkoutPhotoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$checkoutPhotoHash();

  @override
  String toString() {
    return r'checkoutPhotoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List> create(Ref ref) {
    final argument = this.argument as String;
    return checkoutPhoto(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CheckoutPhotoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$checkoutPhotoHash() => r'6d14c7914ee2978f9ed6a911bf2e0da92c492c28';

final class CheckoutPhotoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List>, String> {
  CheckoutPhotoFamily._()
    : super(
        retry: noRetry,
        name: r'checkoutPhotoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CheckoutPhotoProvider call(String id) =>
      CheckoutPhotoProvider._(argument: id, from: this);

  @override
  String toString() => r'checkoutPhotoProvider';
}

@ProviderFor(checkoutPhotoPicker)
final checkoutPhotoPickerProvider = CheckoutPhotoPickerProvider._();

final class CheckoutPhotoPickerProvider
    extends
        $FunctionalProvider<
          Future<List<String>> Function(),
          Future<List<String>> Function(),
          Future<List<String>> Function()
        >
    with $Provider<Future<List<String>> Function()> {
  CheckoutPhotoPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutPhotoPickerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutPhotoPickerHash();

  @$internal
  @override
  $ProviderElement<Future<List<String>> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<List<String>> Function() create(Ref ref) {
    return checkoutPhotoPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<List<String>> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<List<String>> Function()>(
        value,
      ),
    );
  }
}

String _$checkoutPhotoPickerHash() =>
    r'a91b9d0587e0e2a24156fb9bed64cb94d2901eb6';
