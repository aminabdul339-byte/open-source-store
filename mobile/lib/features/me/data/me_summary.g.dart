// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_summary.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /api/wallet`; null while signed out.

@ProviderFor(meWallet)
final meWalletProvider = MeWalletProvider._();

/// `GET /api/wallet`; null while signed out.

final class MeWalletProvider
    extends
        $FunctionalProvider<
          AsyncValue<MeWallet?>,
          MeWallet?,
          FutureOr<MeWallet?>
        >
    with $FutureModifier<MeWallet?>, $FutureProvider<MeWallet?> {
  /// `GET /api/wallet`; null while signed out.
  MeWalletProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'meWalletProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meWalletHash();

  @$internal
  @override
  $FutureProviderElement<MeWallet?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<MeWallet?> create(Ref ref) {
    return meWallet(ref);
  }
}

String _$meWalletHash() => r'c282be9d11895e35c37ba5c7852ddf947ff3cf81';

/// The balance the Me tab shows: the latest answer, else (before the first
/// answer this run, or when it failed) the last balance stored for this
/// session — never a placeholder while a known value exists.

@ProviderFor(meWalletDisplay)
final meWalletDisplayProvider = MeWalletDisplayProvider._();

/// The balance the Me tab shows: the latest answer, else (before the first
/// answer this run, or when it failed) the last balance stored for this
/// session — never a placeholder while a known value exists.

final class MeWalletDisplayProvider
    extends
        $FunctionalProvider<
          AsyncValue<MeWallet?>,
          AsyncValue<MeWallet?>,
          AsyncValue<MeWallet?>
        >
    with $Provider<AsyncValue<MeWallet?>> {
  /// The balance the Me tab shows: the latest answer, else (before the first
  /// answer this run, or when it failed) the last balance stored for this
  /// session — never a placeholder while a known value exists.
  MeWalletDisplayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meWalletDisplayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meWalletDisplayHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<MeWallet?>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<MeWallet?> create(Ref ref) {
    return meWalletDisplay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<MeWallet?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<MeWallet?>>(value),
    );
  }
}

String _$meWalletDisplayHash() => r'658b8360ac200e7ec9ec8360d90a480f987801b0';

/// `GET /api/nav` (what the website's member sidebar reads).

@ProviderFor(meNavCounts)
final meNavCountsProvider = MeNavCountsProvider._();

/// `GET /api/nav` (what the website's member sidebar reads).

final class MeNavCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<({int unpaidShipments, int warehouseParcels})?>,
          ({int unpaidShipments, int warehouseParcels})?,
          FutureOr<({int unpaidShipments, int warehouseParcels})?>
        >
    with
        $FutureModifier<({int unpaidShipments, int warehouseParcels})?>,
        $FutureProvider<({int unpaidShipments, int warehouseParcels})?> {
  /// `GET /api/nav` (what the website's member sidebar reads).
  MeNavCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'meNavCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meNavCountsHash();

  @$internal
  @override
  $FutureProviderElement<({int unpaidShipments, int warehouseParcels})?>
  $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<({int unpaidShipments, int warehouseParcels})?> create(Ref ref) {
    return meNavCounts(ref);
  }
}

String _$meNavCountsHash() => r'cc5ecfcb980926704fc6dc30281534a9519a7214';

/// `GET /api/purchase-orders/counts`, shared with the Purchase Order tabs.

@ProviderFor(mePurchaseOrderCounts)
final mePurchaseOrderCountsProvider = MePurchaseOrderCountsProvider._();

/// `GET /api/purchase-orders/counts`, shared with the Purchase Order tabs.

final class MePurchaseOrderCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<({int after, int awaitingPayment})?>,
          ({int after, int awaitingPayment})?,
          FutureOr<({int after, int awaitingPayment})?>
        >
    with
        $FutureModifier<({int after, int awaitingPayment})?>,
        $FutureProvider<({int after, int awaitingPayment})?> {
  /// `GET /api/purchase-orders/counts`, shared with the Purchase Order tabs.
  MePurchaseOrderCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'mePurchaseOrderCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mePurchaseOrderCountsHash();

  @$internal
  @override
  $FutureProviderElement<({int after, int awaitingPayment})?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({int after, int awaitingPayment})?> create(Ref ref) {
    return mePurchaseOrderCounts(ref);
  }
}

String _$mePurchaseOrderCountsHash() =>
    r'2a712de1002984eb9534546baeb434256210392c';

/// The purchase order count shown on Me.

@ProviderFor(meAwaitingPaymentOrderCount)
final meAwaitingPaymentOrderCountProvider =
    MeAwaitingPaymentOrderCountProvider._();

/// The purchase order count shown on Me.

final class MeAwaitingPaymentOrderCountProvider
    extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// The purchase order count shown on Me.
  MeAwaitingPaymentOrderCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meAwaitingPaymentOrderCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meAwaitingPaymentOrderCountHash();

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    return meAwaitingPaymentOrderCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$meAwaitingPaymentOrderCountHash() =>
    r'bde940c88dc77ddd323fe5cda8dc278bba19354c';

/// [MeCounts] from the two count requests. Pending or failed counts are null.

@ProviderFor(meCounts)
final meCountsProvider = MeCountsProvider._();

/// [MeCounts] from the two count requests. Pending or failed counts are null.

final class MeCountsProvider
    extends $FunctionalProvider<MeCounts, MeCounts, MeCounts>
    with $Provider<MeCounts> {
  /// [MeCounts] from the two count requests. Pending or failed counts are null.
  MeCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meCountsHash();

  @$internal
  @override
  $ProviderElement<MeCounts> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MeCounts create(Ref ref) {
    return meCounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MeCounts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MeCounts>(value),
    );
  }
}

String _$meCountsHash() => r'716cee2643bad4325d56a3b9a854a201d3785e03';
