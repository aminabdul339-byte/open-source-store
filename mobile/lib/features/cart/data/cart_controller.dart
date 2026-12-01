import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/session/session_provider.dart';
import '../cart_badge_provider.dart';
import 'cart_models.dart';
import 'cart_repository.dart';

part 'cart_controller.g.dart';

/// The cart groups as last read or written.
final class CartSnapshot {
  const CartSnapshot(this.groups);

  static const empty = CartSnapshot([]);

  final List<CartGroup> groups;

  List<CartShop> get shops => buildCartShops(groups);

  CartEntry? entry(String id) {
    for (final group in groups) {
      for (final entry in group.entries) {
        if (entry.id == id) return entry;
      }
    }
    return null;
  }

  /// [next] in place of the entry with its id (a write's response).
  CartSnapshot replace(CartEntry next) => CartSnapshot([
    for (final group in groups)
      group.withEntries([
        for (final entry in group.entries) entry.id == next.id ? next : entry,
      ]),
  ]);

  CartSnapshot without(String entryId) => CartSnapshot([
    for (final group in groups)
      if (group.entries.any((entry) => entry.id != entryId))
        group.withEntries([
          for (final entry in group.entries)
            if (entry.id != entryId) entry,
        ]),
  ]);
}

/// Outcome of a delete: the line ids removed so far, and what stopped it.
final class CartRemoveResult {
  const CartRemoveResult(this.removedIds, [this.failure]);

  final List<String> removedIds;
  final ApiFailure? failure;
}

/// Cart state of the Cart tab (`GET /api/cart`) and its writes. Every write
/// refreshes the cart badge.
@Riverpod(retry: noRetry)
class CartController extends _$CartController {
  @override
  Future<CartSnapshot> build() async {
    if (ref.watch(sessionProvider) is! SignedIn) return CartSnapshot.empty;
    final language = ref.watch(contentLocaleProvider);
    return CartSnapshot(await ref.read(cartRepositoryProvider).load(language));
  }

  CartSnapshot get _snapshot => state.value ?? CartSnapshot.empty;

  /// The quantity a request for [wanted] ends up as: at least 1, at most the
  /// stock and 999 (the website clamps the same way).
  static int clampQuantity(int wanted, {int? stock}) => math.max(
    1,
    math.min(wanted, math.min(stock ?? cartMaxQuantity, cartMaxQuantity)),
  );

  /// Sets line [lineId] to [quantity] (clamped). Returns the quantity now on
  /// the server, or null when nothing was sent. Throws an [ApiFailure].
  Future<int?> setQuantity(String lineId, int quantity) async {
    final repository = ref.read(cartRepositoryProvider);
    final language = ref.read(contentLocaleProvider);
    final snapshot = _snapshot;
    final line = snapshot.shops
        .expand((shop) => shop.lines)
        .where((line) => line.id == lineId)
        .firstOrNull;
    if (line == null || line.unavailable) return null;
    final next = clampQuantity(quantity, stock: line.stock);
    if (next == line.quantity) return null;
    final entry = snapshot.entry(line.entryId);
    try {
      final CartEntry updated;
      switch (entry) {
        case StandardEntry():
          updated = await repository.updateQuantity(entry, next, language);
        case ManualEntry():
          updated = await repository.updateManual(
            entry,
            entry.formWithQuantity(line.lineIndex!, next),
          );
        case null:
          return null;
      }
      state = AsyncData(_snapshot.replace(updated));
      ref.invalidate(cartItemCountProvider);
      return switch (updated) {
        StandardEntry() => updated.quantity,
        ManualEntry() => updated.lines[line.lineIndex!].quantity,
      };
    } on Object catch (error) {
      throw mapApiError(error);
    }
  }

  /// Deletes [lineIds] one entry at a time (the website deletes in sequence
  /// and stops at the first failure). A manual entry with other lines left is
  /// updated without the deleted lines instead of being deleted.
  Future<CartRemoveResult> remove(Iterable<String> lineIds) async {
    final repository = ref.read(cartRepositoryProvider);
    final wanted = lineIds.toSet();
    final lines = _snapshot.shops
        .expand((shop) => shop.lines)
        .where((line) => wanted.contains(line.id))
        .toList();
    final entryIds = <String>[];
    for (final line in lines) {
      if (!entryIds.contains(line.entryId)) entryIds.add(line.entryId);
    }
    final removed = <String>[];
    try {
      for (final entryId in entryIds) {
        final entry = _snapshot.entry(entryId);
        final mine = lines.where((line) => line.entryId == entryId).toList();
        switch (entry) {
          case StandardEntry():
            await repository.remove(entry);
            state = AsyncData(_snapshot.without(entryId));
          case ManualEntry():
            final drop = {for (final line in mine) line.lineIndex!};
            if (drop.length >= entry.lines.length) {
              await repository.removeManual(entry);
              state = AsyncData(_snapshot.without(entryId));
            } else {
              final updated = await repository.updateManual(
                entry,
                entry.formWithout(drop),
              );
              state = AsyncData(_snapshot.replace(updated));
            }
          case null:
            continue;
        }
        removed.addAll(mine.map((line) => line.id));
      }
    } on Object catch (error) {
      ref.invalidate(cartItemCountProvider);
      return CartRemoveResult(removed, mapApiError(error));
    }
    ref.invalidate(cartItemCountProvider);
    return CartRemoveResult(removed);
  }

  /// Reloads the cart (pull to refresh, after a version conflict).
  Future<void> reload() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // The screen shows the error state.
    }
    ref.invalidate(cartItemCountProvider);
  }
}
