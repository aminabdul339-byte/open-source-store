import 'package:flutter/foundation.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/api.dart';
import 'purchase_order_models.dart';

part 'purchase_orders.g.dart';

/// What the list asks the server: the `status` tab or filter (empty for ALL)
/// and the order-number search.
@immutable
class PurchaseOrderQuery {
  const PurchaseOrderQuery({this.status = '', this.keyword = ''});

  final String status;
  final String keyword;

  @override
  bool operator ==(Object other) =>
      other is PurchaseOrderQuery &&
      other.status == status &&
      other.keyword == keyword;

  @override
  int get hashCode => Object.hash(status, keyword);
}

class PurchaseOrderRepository {
  const PurchaseOrderRepository(this._api);

  final Api _api;

  Future<PurchaseOrderPage> list(PurchaseOrderQuery query, int page) async {
    final response = await guardApi(
      () => _api.purchaseOrders.listPurchaseOrders(
        page: page,
        pageSize: purchaseOrderPageSize,
        q: query.keyword.isEmpty ? null : query.keyword,
        status: query.status.isEmpty
            ? null
            : ListPurchaseOrdersStatus.fromJson(query.status),
      ),
    );
    final data = response.data;
    return PurchaseOrderPage(
      items: [for (final item in data.items) PurchaseOrder.fromList(item)],
      page: data.page,
      hasMore: data.page * data.pageSize < data.total,
    );
  }

  Future<PurchaseOrder> detail(String id) async {
    final response = await guardApi(
      () => _api.purchaseOrders.getPurchaseOrder(id: id),
    );
    return PurchaseOrder.fromDetail(response.data);
  }

  /// A remark photo of an order (a signed-in read).
  Future<Uint8List> attachment(String orderId, String attachmentId) async =>
      Uint8List.fromList(
        await guardApi(
          () => _api.purchaseOrders.readOrderAttachment(
            id: orderId,
            attachmentId: attachmentId,
          ),
        ),
      );
}

@Riverpod(keepAlive: true)
PurchaseOrderRepository purchaseOrderRepository(Ref ref) =>
    PurchaseOrderRepository(ref.watch(apiProvider));

/// Paged purchase orders of one status and search (infinite scroll in place
/// of the website's pagination). The first build is empty with `hasNextPage`
/// true, so the list asks for page 1.
@riverpod
class PurchaseOrders extends _$PurchaseOrders {
  /// Bumped by [refresh]; answers of older requests are dropped.
  int _generation = 0;

  @override
  PagingState<int, PurchaseOrder> build(PurchaseOrderQuery query) =>
      PagingState<int, PurchaseOrder>();

  /// Loads the next page; also the retry after a failed page.
  Future<void> fetchNextPage() async {
    final current = state;
    if (current.isLoading || !current.hasNextPage) return;
    final generation = _generation;
    final page = current.nextIntPageKey;
    state = current.copyWith(isLoading: true, error: null);
    try {
      final result = await ref
          .read(purchaseOrderRepositoryProvider)
          .list(query, page);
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
      state = PagingState<int, PurchaseOrder>();
      return fetchNextPage();
    }
    try {
      final result = await ref
          .read(purchaseOrderRepositoryProvider)
          .list(query, 1);
      if (!ref.mounted || generation != _generation) return;
      state = PagingState<int, PurchaseOrder>(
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

/// `GET /api/purchase-orders/{id}`, read again whenever the session changes.
@Riverpod(retry: noRetry)
Future<PurchaseOrder> purchaseOrderDetail(Ref ref, String id) {
  ref.watch(sessionProvider);
  return ref.watch(purchaseOrderRepositoryProvider).detail(id);
}

/// A remark photo of an order, read with the session (never a public URL).
@Riverpod(retry: noRetry)
Future<Uint8List> purchaseOrderAttachment(
  Ref ref,
  String orderId,
  String attachmentId,
) {
  ref.watch(sessionProvider);
  return ref
      .watch(purchaseOrderRepositoryProvider)
      .attachment(orderId, attachmentId);
}
