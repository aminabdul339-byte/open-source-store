import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/env.dart';
import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/session/session_provider.dart';
import '../../product/data/favorite_provider.dart';
import 'shop_query.dart';
import 'shop_repository.dart';

part 'shop_subscription.g.dart';

/// Subscription ("Add to Favorites" / "Favorited") of one shop: the website's
/// `useProcurementShopSubscription`. Reads the status once (taps are ignored
/// until then), then updates at once and goes back if the request fails.
/// Shares [FavoriteState] and [FavoriteOutcome] with the product favorite.
@riverpod
class ShopSubscription extends _$ShopSubscription {
  static const _pendingId = '\u0000pending';

  @override
  FavoriteState build(ShopKey key) {
    if (key.channel != null &&
        key.shopId.isNotEmpty &&
        ref.watch(sessionProvider) is SignedIn) {
      unawaited(_load());
    }
    return const FavoriteState();
  }

  Future<void> _load() async {
    final key = this.key;
    try {
      final id = await ref
          .read(shopRepositoryProvider)
          .subscriptionId(key.channel!, key.shopId);
      if (!ref.mounted) return;
      state = state.copyWith(loaded: true, favoriteId: () => id);
    } on Object {
      // The website reads the status again on the first tap; so does
      // [toggle].
      if (ref.mounted) state = state.copyWith(loaded: true);
    }
  }

  Future<FavoriteOutcome> toggle() async {
    if (ref.read(sessionProvider) is! SignedIn) {
      return const FavoriteNeedsSignIn();
    }
    final channel = key.channel;
    if (channel == null || key.shopId.isEmpty) {
      return const FavoriteFailed(UnknownFailure());
    }
    if (!state.loaded || state.pending) return const FavoriteIgnored();
    final repository = ref.read(shopRepositoryProvider);
    final previous = state.favoriteId;
    state = state.copyWith(
      pending: true,
      favoriteId: () => previous == null ? _pendingId : null,
    );
    try {
      final String? next;
      if (previous != null) {
        await repository.unsubscribe(previous);
        next = null;
      } else {
        // The API only accepts an https link: a local http site sends none.
        final link = key.link(ref.read(appEnvironmentProvider).siteOrigin);
        next = await repository.subscribe(
          channel,
          key.shopId,
          name: key.savedName,
          url: link.scheme == 'https' ? link.toString() : null,
        );
      }
      if (ref.mounted) {
        state = state.copyWith(pending: false, favoriteId: () => next);
      }
      return FavoriteChanged(saved: next != null);
    } on Object catch (error) {
      if (ref.mounted) {
        state = state.copyWith(pending: false, favoriteId: () => previous);
      }
      final failure = mapApiError(error);
      if (failure is UnauthorizedFailure) return const FavoriteNeedsSignIn();
      return FavoriteFailed(failure);
    }
  }
}
