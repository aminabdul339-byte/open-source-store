// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'purchase_payment_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(purchasePaymentRepository)
final purchasePaymentRepositoryProvider = PurchasePaymentRepositoryProvider._();

final class PurchasePaymentRepositoryProvider
    extends
        $FunctionalProvider<
          PurchasePaymentRepository,
          PurchasePaymentRepository,
          PurchasePaymentRepository
        >
    with $Provider<PurchasePaymentRepository> {
  PurchasePaymentRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'purchasePaymentRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$purchasePaymentRepositoryHash();

  @$internal
  @override
  $ProviderElement<PurchasePaymentRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PurchasePaymentRepository create(Ref ref) {
    return purchasePaymentRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PurchasePaymentRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PurchasePaymentRepository>(value),
    );
  }
}

String _$purchasePaymentRepositoryHash() =>
    r'f481dc82250ac90e3e2425308544e1d1358ce58a';
