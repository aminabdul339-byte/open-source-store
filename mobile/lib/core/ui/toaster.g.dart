// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toaster.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(toaster)
final toasterProvider = ToasterProvider._();

final class ToasterProvider
    extends $FunctionalProvider<Toaster, Toaster, Toaster>
    with $Provider<Toaster> {
  ToasterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'toasterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$toasterHash();

  @$internal
  @override
  $ProviderElement<Toaster> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Toaster create(Ref ref) {
    return toaster(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Toaster value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Toaster>(value),
    );
  }
}

String _$toasterHash() => r'9e07d4062618c8b1f3ecec12a4ca2340b3b3f7a8';
