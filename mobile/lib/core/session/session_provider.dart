import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'session_store.dart';

part 'session_provider.g.dart';

sealed class SessionState {
  const SessionState();
}

/// Secure storage has not been read yet (first moments after launch).
final class SessionLoading extends SessionState {
  const SessionLoading();
}

final class SignedOut extends SessionState {
  const SignedOut();
}

final class SignedIn extends SessionState {
  const SignedIn(this.token, {this.cachedProfileJson, this.cachedWalletJson});

  final String token;

  /// The profile read with this token during startup.
  final String? cachedProfileJson;

  /// The wallet balance read with this token during startup.
  final String? cachedWalletJson;
}

@Riverpod(keepAlive: true)
class Session extends _$Session {
  Future<void>? _restoring;

  @override
  SessionState build() {
    // Deferred so `state` is initialised before the first read completes.
    final restoreRef = ref;
    _restoring = Future<void>.microtask(() => _restore(restoreRef));
    return const SessionLoading();
  }

  Future<void> _restore(Ref restoreRef) async {
    SessionState restored = const SignedOut();
    try {
      final store = restoreRef.read(sessionStoreProvider);
      final token = await store.read();
      if (token != null && token.isNotEmpty) {
        String? cachedProfileJson;
        String? cachedWalletJson;
        try {
          cachedProfileJson = await store.readProfile(token);
          cachedWalletJson = await store.readWallet(token);
        } on Exception {
          // A cache read failure should not prevent session restoration.
        }
        restored = SignedIn(
          token,
          cachedProfileJson: cachedProfileJson,
          cachedWalletJson: cachedWalletJson,
        );
      }
    } on Object {
      // Unreadable keystore entry (e.g. restored backup): treat as signed out.
    }
    // A sign-in or sign-out that happened while reading wins.
    if (restoreRef.mounted && state is SessionLoading) state = restored;
  }

  /// Resolves once the stored session has been loaded.
  Future<void> get ready => _restoring ?? Future<void>.value();

  /// The current token, waiting for the startup load if needed.
  Future<String?> currentToken() async {
    await ready;
    return switch (state) {
      SignedIn(:final token) => token,
      _ => null,
    };
  }

  /// Stores a token captured from an auth response and marks the user signed in.
  Future<void> signIn(String token) async {
    await ref.read(sessionStoreProvider).write(token);
    state = SignedIn(token);
  }

  Future<void> signOut() async {
    state = const SignedOut();
    await ref.read(sessionStoreProvider).clear();
  }
}

/// Bridges the session to go_router's `refreshListenable`.
final class SessionListenable extends ChangeNotifier {
  void notify() => notifyListeners();
}

@Riverpod(keepAlive: true)
SessionListenable sessionListenable(Ref ref) {
  final listenable = SessionListenable();
  ref
    ..listen(sessionProvider, (_, _) => listenable.notify())
    ..onDispose(listenable.dispose);
  return listenable;
}
