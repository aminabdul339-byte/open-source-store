import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/env.dart';

part 'session_store.g.dart';

/// Persists the signed session token (the `set-auth-token` value) and its
/// cached profile. The token is opaque: never log it or put it in a URL.
///
/// One slot per environment (`session_token_<name>`): a token from one API is
/// meaningless on another, and switching back restores that API's session.
class SessionStore {
  SessionStore(this._storage, {required this.environment});

  final FlutterSecureStorage _storage;
  Future<void> _pending = Future.value();
  bool _leavingEnvironment = false;

  /// The environment name this store belongs to.
  final String environment;

  /// Before environments existed there was a single slot. It was only ever
  /// written against a local API, so it is moved into the `local` slot.
  static const legacyTokenKey = 'session_token';

  static String tokenKeyFor(String environment) => 'session_token_$environment';

  String get _tokenKey => tokenKeyFor(environment);
  String get _profileKey => 'me_cache_$environment';
  String get _walletKey => 'wallet_cache_$environment';

  Future<String?> read() => _inOrder(() async {
    await _migrateLegacyToken();
    return _storage.read(key: _tokenKey);
  });

  Future<void> write(String token) => _inOrder(() async {
    await _storage.delete(key: _profileKey);
    await _storage.delete(key: _walletKey);
    await _storage.write(key: _tokenKey, value: token);
  });

  Future<void> clear() => _inOrder(() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _profileKey);
    await _storage.delete(key: _walletKey);
  });

  Future<String?> readProfile(String token) => _readCache(_profileKey, token);

  Future<void> writeProfile(String token, String? json) =>
      _writeCache(_profileKey, token, json);

  /// Last customer wallet balance (`{"balanceMinor", "currency"}`), shown
  /// until `GET /api/wallet` answers. Bound to [token] like the profile.
  Future<String?> readWallet(String token) => _readCache(_walletKey, token);

  Future<void> writeWallet(String token, String? json) =>
      _writeCache(_walletKey, token, json);

  Future<String?> _readCache(String key, String token) => _inOrder(() async {
    if (_leavingEnvironment || token != await _storage.read(key: _tokenKey)) {
      return null;
    }
    return _storage.read(key: key);
  });

  Future<void> _writeCache(String key, String token, String? json) => _inOrder(
    () async {
      if (_leavingEnvironment || token != await _storage.read(key: _tokenKey)) {
        return;
      }
      if (json == null) {
        await _storage.delete(key: key);
      } else {
        await _storage.write(key: key, value: json);
      }
    },
  );

  /// Before a restart for an environment change, discard the outgoing cache.
  /// Its token stays available for the next time that environment is selected.
  Future<void> clearProfileForEnvironmentSwitch() {
    _leavingEnvironment = true;
    return _inOrder(() async {
      await _storage.delete(key: _profileKey);
      await _storage.delete(key: _walletKey);
    });
  }

  // Keep the token check and cache write together with session changes, so a
  // late profile response cannot recreate a cache that has just been cleared.
  Future<T> _inOrder<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _migrateLegacyToken() async {
    final legacy = await _storage.read(key: legacyTokenKey);
    if (legacy == null) return;
    final localKey = tokenKeyFor('local');
    // Never overwrite a token already stored for local.
    if (await _storage.read(key: localKey) == null) {
      await _storage.delete(key: 'me_cache_local');
      await _storage.write(key: localKey, value: legacy);
    }
    await _storage.delete(key: legacyTokenKey);
  }
}

@Riverpod(keepAlive: true)
SessionStore sessionStore(Ref ref) => SessionStore(
  const FlutterSecureStorage(),
  environment: ref.watch(appEnvironmentProvider).name,
);
