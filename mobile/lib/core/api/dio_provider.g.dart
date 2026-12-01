// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dio_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(dio)
final dioProvider = DioProvider._();

final class DioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  DioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return dio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$dioHash() => r'5376e02262efcfa62095d0cbfa7a8b3bb2855019';

/// Generated API facade (`api.cart`, `api.wallet`, ...). Wrap calls in
/// `guardApi` to get `ApiFailure`s.

@ProviderFor(api)
final apiProvider = ApiProvider._();

/// Generated API facade (`api.cart`, `api.wallet`, ...). Wrap calls in
/// `guardApi` to get `ApiFailure`s.

final class ApiProvider extends $FunctionalProvider<Api, Api, Api>
    with $Provider<Api> {
  /// Generated API facade (`api.cart`, `api.wallet`, ...). Wrap calls in
  /// `guardApi` to get `ApiFailure`s.
  ApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiHash();

  @$internal
  @override
  $ProviderElement<Api> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Api create(Ref ref) {
    return api(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Api value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Api>(value),
    );
  }
}

String _$apiHash() => r'06ad2d5d25ca5e3aed3bc4f4d8c40c02ea9053db';
