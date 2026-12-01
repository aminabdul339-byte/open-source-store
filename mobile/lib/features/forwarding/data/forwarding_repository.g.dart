// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'forwarding_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(forwardingRepository)
final forwardingRepositoryProvider = ForwardingRepositoryProvider._();

final class ForwardingRepositoryProvider
    extends
        $FunctionalProvider<
          ForwardingRepository,
          ForwardingRepository,
          ForwardingRepository
        >
    with $Provider<ForwardingRepository> {
  ForwardingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'forwardingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$forwardingRepositoryHash();

  @$internal
  @override
  $ProviderElement<ForwardingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ForwardingRepository create(Ref ref) {
    return forwardingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ForwardingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ForwardingRepository>(value),
    );
  }
}

String _$forwardingRepositoryHash() =>
    r'9ed6c9e1a5e433c0af3249fb7f2cf48bfd1ce059';

/// One Forwarding list (paged, infinite scroll in place of the website's
/// pagination), per tab. The first build is empty with `hasNextPage` true, so
/// the list asks for page 1.

@ProviderFor(ForwardingList)
final forwardingListProvider = ForwardingListFamily._();

/// One Forwarding list (paged, infinite scroll in place of the website's
/// pagination), per tab. The first build is empty with `hasNextPage` true, so
/// the list asks for page 1.
final class ForwardingListProvider
    extends
        $NotifierProvider<ForwardingList, PagingState<int, ForwardingItem>> {
  /// One Forwarding list (paged, infinite scroll in place of the website's
  /// pagination), per tab. The first build is empty with `hasNextPage` true, so
  /// the list asks for page 1.
  ForwardingListProvider._({
    required ForwardingListFamily super.from,
    required ForwardingTab super.argument,
  }) : super(
         retry: null,
         name: r'forwardingListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$forwardingListHash();

  @override
  String toString() {
    return r'forwardingListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ForwardingList create() => ForwardingList();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PagingState<int, ForwardingItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PagingState<int, ForwardingItem>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ForwardingListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$forwardingListHash() => r'a97b2b0eaade8dc439c14a8204bc6832314642f6';

/// One Forwarding list (paged, infinite scroll in place of the website's
/// pagination), per tab. The first build is empty with `hasNextPage` true, so
/// the list asks for page 1.

final class ForwardingListFamily extends $Family
    with
        $ClassFamilyOverride<
          ForwardingList,
          PagingState<int, ForwardingItem>,
          PagingState<int, ForwardingItem>,
          PagingState<int, ForwardingItem>,
          ForwardingTab
        > {
  ForwardingListFamily._()
    : super(
        retry: null,
        name: r'forwardingListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One Forwarding list (paged, infinite scroll in place of the website's
  /// pagination), per tab. The first build is empty with `hasNextPage` true, so
  /// the list asks for page 1.

  ForwardingListProvider call(ForwardingTab tab) =>
      ForwardingListProvider._(argument: tab, from: this);

  @override
  String toString() => r'forwardingListProvider';
}

/// One Forwarding list (paged, infinite scroll in place of the website's
/// pagination), per tab. The first build is empty with `hasNextPage` true, so
/// the list asks for page 1.

abstract class _$ForwardingList
    extends $Notifier<PagingState<int, ForwardingItem>> {
  late final _$args = ref.$arg as ForwardingTab;
  ForwardingTab get tab => _$args;

  PagingState<int, ForwardingItem> build(ForwardingTab tab);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              PagingState<int, ForwardingItem>,
              PagingState<int, ForwardingItem>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                PagingState<int, ForwardingItem>,
                PagingState<int, ForwardingItem>
              >,
              PagingState<int, ForwardingItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// `GET /api/packages/{id}`, read again whenever the session changes.

@ProviderFor(warehouseParcel)
final warehouseParcelProvider = WarehouseParcelFamily._();

/// `GET /api/packages/{id}`, read again whenever the session changes.

final class WarehouseParcelProvider
    extends $FunctionalProvider<AsyncValue<Package>, Package, FutureOr<Package>>
    with $FutureModifier<Package>, $FutureProvider<Package> {
  /// `GET /api/packages/{id}`, read again whenever the session changes.
  WarehouseParcelProvider._({
    required WarehouseParcelFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'warehouseParcelProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$warehouseParcelHash();

  @override
  String toString() {
    return r'warehouseParcelProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Package> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Package> create(Ref ref) {
    final argument = this.argument as String;
    return warehouseParcel(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is WarehouseParcelProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$warehouseParcelHash() => r'89b85675b83753b4bf5a832790e7c65632bfed8a';

/// `GET /api/packages/{id}`, read again whenever the session changes.

final class WarehouseParcelFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Package>, String> {
  WarehouseParcelFamily._()
    : super(
        retry: noRetry,
        name: r'warehouseParcelProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /api/packages/{id}`, read again whenever the session changes.

  WarehouseParcelProvider call(String id) =>
      WarehouseParcelProvider._(argument: id, from: this);

  @override
  String toString() => r'warehouseParcelProvider';
}

/// `GET /api/shipments/{id}/tracking` for the tracking sheet.

@ProviderFor(shipmentTracking)
final shipmentTrackingProvider = ShipmentTrackingFamily._();

/// `GET /api/shipments/{id}/tracking` for the tracking sheet.

final class ShipmentTrackingProvider
    extends
        $FunctionalProvider<
          AsyncValue<CarrierTracking>,
          CarrierTracking,
          FutureOr<CarrierTracking>
        >
    with $FutureModifier<CarrierTracking>, $FutureProvider<CarrierTracking> {
  /// `GET /api/shipments/{id}/tracking` for the tracking sheet.
  ShipmentTrackingProvider._({
    required ShipmentTrackingFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'shipmentTrackingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shipmentTrackingHash();

  @override
  String toString() {
    return r'shipmentTrackingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CarrierTracking> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CarrierTracking> create(Ref ref) {
    final argument = this.argument as String;
    return shipmentTracking(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShipmentTrackingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shipmentTrackingHash() => r'1dc79c95f4d502d473c28b7c51d8eab3f296ada3';

/// `GET /api/shipments/{id}/tracking` for the tracking sheet.

final class ShipmentTrackingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CarrierTracking>, String> {
  ShipmentTrackingFamily._()
    : super(
        retry: noRetry,
        name: r'shipmentTrackingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /api/shipments/{id}/tracking` for the tracking sheet.

  ShipmentTrackingProvider call(String shipmentId) =>
      ShipmentTrackingProvider._(argument: shipmentId, from: this);

  @override
  String toString() => r'shipmentTrackingProvider';
}

/// A warehouse photo of this API, read with the session (never a public URL).

@ProviderFor(forwardingPhoto)
final forwardingPhotoProvider = ForwardingPhotoFamily._();

/// A warehouse photo of this API, read with the session (never a public URL).

final class ForwardingPhotoProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List>,
          Uint8List,
          FutureOr<Uint8List>
        >
    with $FutureModifier<Uint8List>, $FutureProvider<Uint8List> {
  /// A warehouse photo of this API, read with the session (never a public URL).
  ForwardingPhotoProvider._({
    required ForwardingPhotoFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'forwardingPhotoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$forwardingPhotoHash();

  @override
  String toString() {
    return r'forwardingPhotoProvider'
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
    return forwardingPhoto(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ForwardingPhotoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$forwardingPhotoHash() => r'84deb92f54be6abbf9f141efa01a1e81236b0a79';

/// A warehouse photo of this API, read with the session (never a public URL).

final class ForwardingPhotoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List>, String> {
  ForwardingPhotoFamily._()
    : super(
        retry: noRetry,
        name: r'forwardingPhotoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A warehouse photo of this API, read with the session (never a public URL).

  ForwardingPhotoProvider call(String id) =>
      ForwardingPhotoProvider._(argument: id, from: this);

  @override
  String toString() => r'forwardingPhotoProvider';
}
