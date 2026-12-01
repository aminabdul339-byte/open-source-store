// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'checkout_draft.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CheckoutDraftStore)
final checkoutDraftStoreProvider = CheckoutDraftStoreProvider._();

final class CheckoutDraftStoreProvider
    extends $NotifierProvider<CheckoutDraftStore, CheckoutDraft?> {
  CheckoutDraftStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutDraftStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutDraftStoreHash();

  @$internal
  @override
  CheckoutDraftStore create() => CheckoutDraftStore();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckoutDraft? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckoutDraft?>(value),
    );
  }
}

String _$checkoutDraftStoreHash() =>
    r'99c3e0bd22b936f4d445738bf15278dcaddaaa34';

abstract class _$CheckoutDraftStore extends $Notifier<CheckoutDraft?> {
  CheckoutDraft? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CheckoutDraft?, CheckoutDraft?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CheckoutDraft?, CheckoutDraft?>,
              CheckoutDraft?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
