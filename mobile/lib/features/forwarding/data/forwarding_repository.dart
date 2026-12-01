import 'dart:typed_data';

import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/api.dart';
import 'forwarding_models.dart';

part 'forwarding_repository.g.dart';

/// Every Forwarding call of the customer API: the warehouse parcels, the
/// shipments, one parcel, its exceptions, the tracking and the checkout a Pay
/// button opens. Amounts, weights and states are the server's.
class ForwardingRepository {
  const ForwardingRepository(this._api);

  final Api _api;

  /// Page [page] of the Warehouse tab: the received parcels
  /// (`status=received`, as the website asks).
  Future<ForwardingBatch> parcels(int page) async {
    final response = await guardApi(
      () => _api.packages.listPackages(
        page: page,
        pageSize: warehousePageSize,
        status: 'received',
      ),
    );
    final data = response.data;
    return ForwardingBatch(
      items: [for (final parcel in data.items) ParcelItem(parcel)],
      page: data.page,
      hasMore: data.page * data.pageSize < data.total,
    );
  }

  /// Page [page] of the shipments of [status] (`all`, `consolidating`, …).
  Future<ForwardingBatch> shipments(String status, int page) async {
    final response = await guardApi(
      () => _api.shipments.listShipments(
        page: page,
        pageSize: shipmentPageSize,
        status: status,
      ),
    );
    final data = response.data;
    return ForwardingBatch(
      items: [for (final shipment in data.items) ShipmentItem(shipment)],
      page: data.page,
      hasMore: data.page * data.pageSize < data.total,
    );
  }

  Future<Package> parcel(String id) async =>
      (await guardApi(() => _api.packages.getPackage(id: id))).data;

  /// `DELETE /api/packages/{id}`: only a pending (pre-alerted) package.
  Future<void> deletePending(String id) async {
    await guardApi(() => _api.packages.deletePendingPackage(id: id));
  }

  /// `POST /api/packages/{id}/exceptions` with the action code the server
  /// offered.
  Future<ExceptionOutcome> resolveException(String id, String code) async {
    final response = await guardApi(
      () => _api.packages.resolvePackageException(
        id: id,
        body: ResolvePackageExceptionRequest(
          action: ResolvePackageExceptionRequestAction.fromJson(code),
        ),
      ),
    );
    final result = response.data;
    final support = result.asObject;
    if (result.hasObject && support != null) {
      return ExceptionSupport(
        email: support.supportEmail,
        context: support.context,
      );
    }
    return const ExceptionResolved();
  }

  /// `POST /api/checkout` for one shipment; the id of the checkout the Pay
  /// page reads.
  Future<String> createCheckout(String shipmentId) async {
    final response = await guardApi(
      () => _api.payments.createCheckout(
        body: CreateCheckoutRequest(shipmentIds: [shipmentId]),
      ),
    );
    return response.data.id;
  }

  Future<CarrierTracking> tracking(String shipmentId) async =>
      (await guardApi(() => _api.shipments.getCarrierTracking(id: shipmentId)))
          .data;

  /// A warehouse photo kept by this API (`/api/photos/{id}`), read with the
  /// session.
  Future<Uint8List> photo(String id) async =>
      Uint8List.fromList(await guardApi(() => _api.files.getPhoto(id: id)));
}

@Riverpod(keepAlive: true)
ForwardingRepository forwardingRepository(Ref ref) =>
    ForwardingRepository(ref.watch(apiProvider));

/// One Forwarding list (paged, infinite scroll in place of the website's
/// pagination), per tab. The first build is empty with `hasNextPage` true, so
/// the list asks for page 1.
@riverpod
class ForwardingList extends _$ForwardingList {
  /// Bumped by [refresh]; answers of older requests are dropped.
  int _generation = 0;

  @override
  PagingState<int, ForwardingItem> build(ForwardingTab tab) =>
      PagingState<int, ForwardingItem>();

  Future<ForwardingBatch> _load(int page) {
    final repository = ref.read(forwardingRepositoryProvider);
    final status = tab.status;
    return status == null
        ? repository.parcels(page)
        : repository.shipments(status, page);
  }

  /// Loads the next page; also the retry after a failed page.
  Future<void> fetchNextPage() async {
    final current = state;
    if (current.isLoading || !current.hasNextPage) return;
    final generation = _generation;
    final page = current.nextIntPageKey;
    state = current.copyWith(isLoading: true, error: null);
    try {
      final result = await _load(page);
      if (!ref.mounted || generation != _generation) return;
      final now = state;
      state = now.copyWith(
        pages: [...now.pages, result.items],
        keys: [...now.keys, page],
        hasNextPage: result.hasMore,
        isLoading: false,
        error: null,
      );
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: mapApiError(error));
    }
  }

  /// Pull to refresh: reloads page 1 and replaces the list when it arrives.
  /// Throws the `ApiFailure` when it fails and there are items to keep; with
  /// nothing shown the failure is the screen's error state.
  Future<void> refresh() async {
    final generation = ++_generation;
    if (state.pages.isEmpty) {
      state = PagingState<int, ForwardingItem>();
      return fetchNextPage();
    }
    try {
      final result = await _load(1);
      if (!ref.mounted || generation != _generation) return;
      state = PagingState<int, ForwardingItem>(
        pages: [result.items],
        keys: const [1],
        hasNextPage: result.hasMore,
      );
    } on Object catch (error) {
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(isLoading: false);
      }
      throw mapApiError(error);
    }
  }
}

/// `GET /api/packages/{id}`, read again whenever the session changes.
@Riverpod(retry: noRetry)
Future<Package> warehouseParcel(Ref ref, String id) {
  ref.watch(sessionProvider);
  return ref.watch(forwardingRepositoryProvider).parcel(id);
}

/// `GET /api/shipments/{id}/tracking` for the tracking sheet.
@Riverpod(retry: noRetry)
Future<CarrierTracking> shipmentTracking(Ref ref, String shipmentId) =>
    ref.watch(forwardingRepositoryProvider).tracking(shipmentId);

/// A warehouse photo of this API, read with the session (never a public URL).
@Riverpod(retry: noRetry)
Future<Uint8List> forwardingPhoto(Ref ref, String id) {
  ref.watch(sessionProvider);
  return ref.watch(forwardingRepositoryProvider).photo(id);
}
