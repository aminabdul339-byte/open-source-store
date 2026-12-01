import 'dart:async';
import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/session/session_provider.dart';
import '../../../core/session/session_store.dart';

part 'me_summary.g.dart';

/// The customer wallet (`GET /api/wallet`): minor units of the wallet's own
/// currency. Never the HioBuy fulfillment wallet.
final class MeWallet {
  const MeWallet({required this.balanceMinor, required this.currency});

  final int balanceMinor;
  final String currency;
}

/// Counts the Me tab turns into badges. Each field is null when its request
/// has not answered (or failed): no badge, never a guessed 0.
final class MeCounts {
  const MeCounts({
    this.warehouseParcels,
    this.unpaidShipments,
    this.awaitingPaymentOrders,
  });

  /// `GET /api/nav` `warehouseParcels`: parcels received at the warehouse
  /// (the Warehouse tab's `status=received` list).
  final int? warehouseParcels;

  /// `GET /api/nav` `unpaidShipments`: the website's "Parcel" menu badge.
  final int? unpaidShipments;

  /// `GET /api/purchase-orders/counts` `data.awaiting_payment`.
  final int? awaitingPaymentOrders;
}

/// `GET /api/wallet`; null while signed out.
@Riverpod(retry: noRetry)
Future<MeWallet?> meWallet(Ref ref) async {
  final session = ref.watch(sessionProvider);
  if (session is! SignedIn) return null;
  final store = ref.read(sessionStoreProvider);
  final response = await guardApi(
    () => ref.read(apiProvider).wallet.getWallet(),
  );
  final wallet = response.data;
  final result = MeWallet(
    balanceMinor: wallet.balanceFen,
    currency: wallet.currency,
  );
  // Remembered for the next start; the store drops it if the session moved
  // on. A storage failure only loses the shortcut.
  unawaited(
    store
        .writeWallet(
          session.token,
          jsonEncode({
            'balanceMinor': result.balanceMinor,
            'currency': result.currency,
          }),
        )
        .catchError((Object _) {}),
  );
  return result;
}

/// The balance the Me tab shows: the latest answer, else (before the first
/// answer this run, or when it failed) the last balance stored for this
/// session — never a placeholder while a known value exists.
@riverpod
AsyncValue<MeWallet?> meWalletDisplay(Ref ref) {
  final network = ref.watch(meWalletProvider);
  final latest = network.value;
  if (latest != null) return AsyncData(latest);
  final session = ref.watch(sessionProvider);
  if (session is SignedIn) {
    final cached = _decodeWallet(session.cachedWalletJson);
    if (cached != null) return AsyncData(cached);
  }
  return network;
}

MeWallet? _decodeWallet(String? json) {
  if (json == null) return null;
  try {
    final map = jsonDecode(json) as Map<String, Object?>;
    return MeWallet(
      balanceMinor: map['balanceMinor']! as int,
      currency: map['currency']! as String,
    );
  } on Object {
    return null;
  }
}

/// `GET /api/nav` (what the website's member sidebar reads).
@Riverpod(retry: noRetry)
Future<({int warehouseParcels, int unpaidShipments})?> meNavCounts(
  Ref ref,
) async {
  if (ref.watch(sessionProvider) is! SignedIn) return null;
  final response = await guardApi(
    () => ref.read(apiProvider).workspace.getNavigationCounts(),
  );
  final nav = response.data;
  return (
    warehouseParcels: nav.warehouseParcels,
    unpaidShipments: nav.unpaidShipments,
  );
}

/// `GET /api/purchase-orders/counts`, shared with the Purchase Order tabs.
@Riverpod(retry: noRetry)
Future<({int awaitingPayment, int after})?> mePurchaseOrderCounts(
  Ref ref,
) async {
  if (ref.watch(sessionProvider) is! SignedIn) return null;
  final response = await guardApi(
    () => ref.read(apiProvider).purchaseOrders.countPurchaseOrders(),
  );
  final counts = response.data;
  return (awaitingPayment: counts.awaitingPayment, after: counts.after);
}

/// The purchase order count shown on Me.
@riverpod
int? meAwaitingPaymentOrderCount(Ref ref) {
  final orders = ref.watch(mePurchaseOrderCountsProvider);
  // A refresh keeps the last number; nothing before the first answer.
  return orders.hasError ? null : orders.value?.awaitingPayment;
}

/// [MeCounts] from the two count requests. Pending or failed counts are null.
@riverpod
MeCounts meCounts(Ref ref) {
  final nav = ref.watch(meNavCountsProvider);
  final navCounts = nav.hasError ? null : nav.value;
  return MeCounts(
    warehouseParcels: navCounts?.warehouseParcels,
    unpaidShipments: navCounts?.unpaidShipments,
    awaitingPaymentOrders: ref.watch(meAwaitingPaymentOrderCountProvider),
  );
}
