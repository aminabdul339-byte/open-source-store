import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'env.g.dart';

/// One API target the app can talk to.
@immutable
class EnvPreset {
  const EnvPreset({
    required this.name,
    required this.apiBaseUrl,
    required this.siteOrigin,
  });

  final String name;

  /// Origin the generated client paths (`/api/...`) are appended to.
  final String apiBaseUrl;

  /// The website's origin: email links and the Turnstile page use it. The API
  /// only accepts a `callbackURL` on its own origin (or one in
  /// `CLIENT_API_ORIGINS`), so it equals [apiBaseUrl] for every preset here.
  final String siteOrigin;
}

/// Host of the Android emulator's machine (the emulator's own 127.0.0.1 is
/// the emulator itself).
const androidEmulatorHost = '10.0.2.2';

const _localPort = 8787;

/// The named environments. To add `staging` once it exists, append another
/// [EnvPreset] here (https only) and nothing else: the resolver, the in-app
/// switcher and the per-environment session key pick it up.
List<EnvPreset> environmentPresets({required bool android}) {
  final host = android ? androidEmulatorHost : '127.0.0.1';
  final local = 'http://$host:$_localPort';
  return [
    EnvPreset(name: 'local', apiBaseUrl: local, siteOrigin: local),
    // Same-origin like the website: the API lives under `/api` on this host.
    const EnvPreset(
      name: 'prod',
      apiBaseUrl: 'https://store.demo.hiobuy.com',
      siteOrigin: 'https://store.demo.hiobuy.com',
    ),
  ];
}

/// Name used when `API_BASE_URL` / `SITE_ORIGIN` are given.
const customEnvironmentName = 'custom';

const defaultAppName = 'Hiobuy';

/// Thrown at startup for a configuration the app must not run with.
class EnvConfigException implements Exception {
  const EnvConfigException(this.message);

  final String message;

  @override
  String toString() => 'EnvConfigException: $message';
}

/// The resolved API environment of this run.
@immutable
class AppEnvironment {
  const AppEnvironment({
    required this.name,
    required this.apiBaseUrl,
    required this.siteOrigin,
    this.appName = defaultAppName,
    this.lockedReason,
  });

  final String name;
  final String apiBaseUrl;
  final String siteOrigin;
  final String appName;

  /// Why the in-app switcher cannot change the environment, or null when it
  /// can (set for a compile-time `ENV` / custom URL pair).
  final String? lockedReason;

  bool get isLocked => lockedReason != null;
}

// Compile-time inputs (`--dart-define=...`). All optional.
const _envDefine = String.fromEnvironment('ENV');
const _apiBaseUrlDefine = String.fromEnvironment('API_BASE_URL');
const _siteOriginDefine = String.fromEnvironment('SITE_ORIGIN');
const _appNameDefine = String.fromEnvironment('APP_NAME');

bool _isHttps(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

bool _isAbsolute(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.hasScheme && uri.host.isNotEmpty;
}

/// Picks the environment. Order: compile-time `ENV` (unknown name throws);
/// else, in debug / profile builds only, [savedName] (the in-app switcher's
/// choice); else `local` in debug / profile and `prod` in release.
/// `API_BASE_URL` + `SITE_ORIGIN` (both or neither) select a one-off
/// `custom` target instead. Release builds must resolve to https URLs.
///
/// All inputs default to the real build; tests pass them explicitly.
AppEnvironment resolveEnvironment({
  String envDefine = _envDefine,
  String apiBaseUrl = _apiBaseUrlDefine,
  String siteOrigin = _siteOriginDefine,
  String appName = _appNameDefine,
  String? savedName,
  bool isRelease = kReleaseMode,
  bool? isAndroid,
}) {
  final android = isAndroid ?? defaultTargetPlatform == TargetPlatform.android;
  final name = appName.isEmpty ? defaultAppName : appName;
  final presets = environmentPresets(android: android);

  final AppEnvironment resolved;
  if (apiBaseUrl.isNotEmpty || siteOrigin.isNotEmpty) {
    if (apiBaseUrl.isEmpty || siteOrigin.isEmpty) {
      throw const EnvConfigException(
        'API_BASE_URL and SITE_ORIGIN must be given together.',
      );
    }
    if (envDefine.isNotEmpty) {
      throw const EnvConfigException(
        'Use either ENV or API_BASE_URL + SITE_ORIGIN, not both.',
      );
    }
    if (!_isAbsolute(apiBaseUrl) || !_isAbsolute(siteOrigin)) {
      throw const EnvConfigException(
        'API_BASE_URL and SITE_ORIGIN must be absolute URLs.',
      );
    }
    resolved = AppEnvironment(
      name: customEnvironmentName,
      apiBaseUrl: apiBaseUrl,
      siteOrigin: siteOrigin,
      appName: name,
      lockedReason: 'API_BASE_URL / SITE_ORIGIN were set at build time.',
    );
  } else {
    EnvPreset? preset;
    String? lockedReason;
    if (envDefine.isNotEmpty) {
      preset = presets.where((p) => p.name == envDefine).firstOrNull;
      if (preset == null) {
        throw EnvConfigException(
          'Unknown ENV "$envDefine". Known environments: '
          '${presets.map((p) => p.name).join(', ')}.',
        );
      }
      lockedReason = '--dart-define=ENV=$envDefine was set at build time.';
    } else if (!isRelease && savedName != null) {
      preset = presets.where((p) => p.name == savedName).firstOrNull;
    }
    preset ??= presets.firstWhere(
      (p) => p.name == (isRelease ? 'prod' : 'local'),
    );
    resolved = AppEnvironment(
      name: preset.name,
      apiBaseUrl: preset.apiBaseUrl,
      siteOrigin: preset.siteOrigin,
      appName: name,
      lockedReason: lockedReason,
    );
  }

  if (isRelease &&
      !(_isHttps(resolved.apiBaseUrl) && _isHttps(resolved.siteOrigin))) {
    throw EnvConfigException(
      'Release builds must use https URLs, but "${resolved.name}" resolves to '
      '${resolved.apiBaseUrl} / ${resolved.siteOrigin}.',
    );
  }
  return resolved;
}

/// The one place everything reads the environment from (dio base URL, site
/// origin, Turnstile, session key, app title). `main` overrides it with the
/// value resolved from the saved choice; the default resolves without one.
@Riverpod(keepAlive: true)
AppEnvironment appEnvironment(Ref ref) => resolveEnvironment();
