import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/session/session_provider.dart';
import 'product_repository.dart';

part 'favorite_provider.g.dart';

/// Identifies a product for favorites: marketplace channel and item id.
class FavoriteKey {
  const FavoriteKey(this.channel, this.productId);

  final String channel;
  final String productId;

  @override
  bool operator ==(Object other) =>
      other is FavoriteKey &&
      other.channel == channel &&
      other.productId == productId;

  @override
  int get hashCode => Object.hash(channel, productId);
}

class FavoriteState {
  const FavoriteState({
    this.loaded = false,
    this.favoriteId,
    this.pending = false,
  });

  /// The favorite status has been read (taps are ignored before that).
  final bool loaded;

  /// The favorite's id, null when not a favorite.
  final String? favoriteId;

  /// An add / remove request is in flight.
  final bool pending;

  /// What the heart shows: filled for a favorite, including one being added.
  bool get isFavorite => favoriteId != null;

  FavoriteState copyWith({
    bool? loaded,
    String? Function()? favoriteId,
    bool? pending,
  }) => FavoriteState(
    loaded: loaded ?? this.loaded,
    favoriteId: favoriteId == null ? this.favoriteId : favoriteId(),
    pending: pending ?? this.pending,
  );
}

/// Result of [ProductFavorite.toggle].
sealed class FavoriteOutcome {
  const FavoriteOutcome();
}

/// Not signed in or the session ended: go to sign-in.
final class FavoriteNeedsSignIn extends FavoriteOutcome {
  const FavoriteNeedsSignIn();
}

/// Added ([saved] true) or removed.
final class FavoriteChanged extends FavoriteOutcome {
  const FavoriteChanged({required this.saved});
  final bool saved;
}

/// The request failed; the heart is back where it was.
final class FavoriteFailed extends FavoriteOutcome {
  const FavoriteFailed(this.failure);
  final ApiFailure failure;
}

/// The tap was ignored (status still loading, or a request in flight).
final class FavoriteIgnored extends FavoriteOutcome {
  const FavoriteIgnored();
}

/// Favorite state of one product (`GET/POST /api/favorites`, `DELETE
/// /api/favorites/{id}`): the heart updates at once and goes back if the
/// request fails.
@riverpod
class ProductFavorite extends _$ProductFavorite {
  static const _pendingId = '\u0000pending';

  @override
  FavoriteState build(FavoriteKey key) {
    if (ref.watch(sessionProvider) is SignedIn) {
      unawaited(_load());
    }
    return const FavoriteState();
  }

  Future<void> _load() async {
    final key = this.key;
    try {
      final id = await ref
          .read(productRepositoryProvider)
          .favoriteId(key.channel, key.productId);
      if (!ref.mounted) return;
      state = state.copyWith(loaded: true, favoriteId: () => id);
    } on Object {
      // The website then reads the status again on the first tap; so does
      // [toggle].
      if (ref.mounted) state = state.copyWith(loaded: true);
    }
  }

  Future<FavoriteOutcome> toggle() async {
    if (ref.read(sessionProvider) is! SignedIn) {
      return const FavoriteNeedsSignIn();
    }
    if (!state.loaded || state.pending) return const FavoriteIgnored();
    final repository = ref.read(productRepositoryProvider);
    final previous = state.favoriteId;
    state = state.copyWith(
      pending: true,
      favoriteId: () => previous == null ? _pendingId : null,
    );
    try {
      final String? next;
      if (previous != null) {
        await repository.removeFavorite(previous);
        next = null;
      } else {
        next = await repository.addFavorite(key.channel, key.productId);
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
