import 'dart:async';
import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/session/session_provider.dart';
import '../../../core/session/session_store.dart';
import '../../../gen/api.dart';
import 'auth_repository.dart';

part 'me_provider.g.dart';

/// The network result for `GET /api/me`. Invalidate this provider to refresh;
/// its future waits for the request even when [meProfileProvider] has a value.
@Riverpod(keepAlive: true, retry: noRetry)
Future<Me?> me(Ref ref) async {
  final session = ref.watch(sessionProvider);
  if (session is! SignedIn) return null;
  final cache = ref.watch(_cachedMeProvider(session).notifier);
  final cacheReady = ref.read(_cachedMeProvider(session).future);
  final repository = ref.read(authRepositoryProvider);

  var disposed = false;
  ref.onDispose(() => disposed = true);

  await cacheReady;
  if (disposed) return null;
  final fresh = await repository.fetchMe();
  if (!disposed) await cache.save(fresh);
  return fresh;
}

/// Profile for display. Only the active session's cache may fill a pending
/// request or a failed refresh.
@Riverpod(keepAlive: true)
AsyncValue<Me?> meProfile(Ref ref) {
  final session = ref.watch(sessionProvider);
  final network = ref.watch(meProvider);
  if (!network.isLoading &&
      (!network.hasError || network.error is UnauthorizedFailure)) {
    return network.unwrapPrevious();
  }
  if (session is SignedIn) {
    final cached = ref.watch(_cachedMeProvider(session)).value;
    if (cached != null) return AsyncData(cached);
  }
  return network.unwrapPrevious();
}

@riverpod
class _CachedMe extends _$CachedMe {
  @override
  FutureOr<Me?> build(SignedIn session) {
    final json = session.cachedProfileJson;
    if (json == null) return null;
    try {
      return Me.fromJson(jsonDecode(json) as Map<String, Object?>);
    } on Object {
      return _persist(null).then((_) => null);
    }
  }

  Future<void> save(Me profile) {
    state = AsyncData(profile);
    return _persist(jsonEncode(profile.toJson()));
  }

  Future<void> _persist(String? json) async {
    try {
      await ref.read(sessionStoreProvider).writeProfile(session.token, json);
    } on Exception {
      // A storage failure leaves the network path available.
    }
  }
}
