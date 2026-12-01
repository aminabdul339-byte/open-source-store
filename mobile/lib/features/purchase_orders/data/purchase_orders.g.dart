// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'purchase_orders.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(purchaseOrderRepository)
final purchaseOrderRepositoryProvider = PurchaseOrderRepositoryProvider._();

final class PurchaseOrderRepositoryProvider
    extends
        $FunctionalProvider<
          PurchaseOrderRepository,
          PurchaseOrderRepository,
          PurchaseOrderRepository
        >
    with $Provider<PurchaseOrderRepository> {
  PurchaseOrderRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'purchaseOrderRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$purchaseOrderRepositoryHash();

  @$internal
  @override
  $ProviderElement<PurchaseOrderRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PurchaseOrderRepository create(Ref ref) {
    return purchaseOrderRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PurchaseOrderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PurchaseOrderRepository>(value),
    );
  }
}

String _$purchaseOrderRepositoryHash() =>
    r'12e594393bb9d085c49f72e22beddc46a68f5077';

/// Paged purchase orders of one status and search (infinite scroll in place
/// of the website's pagination). The first build is empty with `hasNextPage`
/// true, so the list asks for page 1.

@ProviderFor(PurchaseOrders)
final purchaseOrdersProvider = PurchaseOrdersFamily._();

/// Paged purchase orders of one status and search (infinite scroll in place
/// of the website's pagination). The first build is empty with `hasNextPage`
/// true, so the list asks for page 1.
final class PurchaseOrdersProvider
    extends $NotifierProvider<PurchaseOrders, PagingState<int, PurchaseOrder>> {
  /// Paged purchase orders of one status and search (infinite scroll in place
  /// of the website's pagination). The first build is empty with `hasNextPage`
  /// true, so the list asks for page 1.
  PurchaseOrdersProvider._({
    required PurchaseOrdersFamily super.from,
    required PurchaseOrderQuery super.argument,
  }) : super(
         retry: null,
         name: r'purchaseOrdersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$purchaseOrdersHash();

  @override
  String toString() {
    return r'purchaseOrdersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PurchaseOrders create() => PurchaseOrders();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PagingState<int, PurchaseOrder> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PagingState<int, PurchaseOrder>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PurchaseOrdersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$purchaseOrdersHash() => r'df8e096b3729c18aafa8e945a00fef2506be91cb';

/// Paged purchase orders of one status and search (infinite scroll in place
/// of the website's pagination). The first build is empty with `hasNextPage`
/// true, so the list asks for page 1.

final class PurchaseOrdersFamily extends $Family
    with
        $ClassFamilyOverride<
          PurchaseOrders,
          PagingState<int, PurchaseOrder>,
          PagingState<int, PurchaseOrder>,
          PagingState<int, PurchaseOrder>,
          PurchaseOrderQuery
        > {
  PurchaseOrdersFamily._()
    : super(
        retry: null,
        name: r'purchaseOrdersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Paged purchase orders of one status and search (infinite scroll in place
  /// of the website's pagination). The first build is empty with `hasNextPage`
  /// true, so the list asks for page 1.

  PurchaseOrdersProvider call(PurchaseOrderQuery query) =>
      PurchaseOrdersProvider._(argument: query, from: this);

  @override
  String toString() => r'purchaseOrdersProvider';
}

/// Paged purchase orders of one status and search (infinite scroll in place
/// of the website's pagination). The first build is empty with `hasNextPage`
/// true, so the list asks for page 1.

abstract class _$PurchaseOrders
    extends $Notifier<PagingState<int, PurchaseOrder>> {
  late final _$args = ref.$arg as PurchaseOrderQuery;
  PurchaseOrderQuery get query => _$args;

  PagingState<int, PurchaseOrder> build(PurchaseOrderQuery query);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              PagingState<int, PurchaseOrder>,
              PagingState<int, PurchaseOrder>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                PagingState<int, PurchaseOrder>,
                PagingState<int, PurchaseOrder>
              >,
              PagingState<int, PurchaseOrder>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// `GET /api/purchase-orders/{id}`, read again whenever the session changes.

@ProviderFor(purchaseOrderDetail)
final purchaseOrderDetailProvider = PurchaseOrderDetailFamily._();

/// `GET /api/purchase-orders/{id}`, read again whenever the session changes.

final class PurchaseOrderDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<PurchaseOrder>,
          PurchaseOrder,
          FutureOr<PurchaseOrder>
        >
    with $FutureModifier<PurchaseOrder>, $FutureProvider<PurchaseOrder> {
  /// `GET /api/purchase-orders/{id}`, read again whenever the session changes.
  PurchaseOrderDetailProvider._({
    required PurchaseOrderDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'purchaseOrderDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$purchaseOrderDetailHash();

  @override
  String toString() {
    return r'purchaseOrderDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PurchaseOrder> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PurchaseOrder> create(Ref ref) {
    final argument = this.argument as String;
    return purchaseOrderDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PurchaseOrderDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$purchaseOrderDetailHash() =>
    r'6ea4aab033eb86541c0e0c8584d3588a9d642b21';

/// `GET /api/purchase-orders/{id}`, read again whenever the session changes.

final class PurchaseOrderDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PurchaseOrder>, String> {
  PurchaseOrderDetailFamily._()
    : super(
        retry: noRetry,
        name: r'purchaseOrderDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /api/purchase-orders/{id}`, read again whenever the session changes.

  PurchaseOrderDetailProvider call(String id) =>
      PurchaseOrderDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'purchaseOrderDetailProvider';
}

/// A remark photo of an order, read with the session (never a public URL).

@ProviderFor(purchaseOrderAttachment)
final purchaseOrderAttachmentProvider = PurchaseOrderAttachmentFamily._();

/// A remark photo of an order, read with the session (never a public URL).

final class PurchaseOrderAttachmentProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List>,
          Uint8List,
          FutureOr<Uint8List>
        >
    with $FutureModifier<Uint8List>, $FutureProvider<Uint8List> {
  /// A remark photo of an order, read with the session (never a public URL).
  PurchaseOrderAttachmentProvider._({
    required PurchaseOrderAttachmentFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: noRetry,
         name: r'purchaseOrderAttachmentProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$purchaseOrderAttachmentHash();

  @override
  String toString() {
    return r'purchaseOrderAttachmentProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List> create(Ref ref) {
    final argument = this.argument as (String, String);
    return purchaseOrderAttachment(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is PurchaseOrderAttachmentProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$purchaseOrderAttachmentHash() =>
    r'f0c2b7ce0f28d85b73a62e7ecb3ce9862850870e';

/// A remark photo of an order, read with the session (never a public URL).

final class PurchaseOrderAttachmentFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List>, (String, String)> {
  PurchaseOrderAttachmentFamily._()
    : super(
        retry: noRetry,
        name: r'purchaseOrderAttachmentProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A remark photo of an order, read with the session (never a public URL).

  PurchaseOrderAttachmentProvider call(String orderId, String attachmentId) =>
      PurchaseOrderAttachmentProvider._(
        argument: (orderId, attachmentId),
        from: this,
      );

  @override
  String toString() => r'purchaseOrderAttachmentProvider';
}
