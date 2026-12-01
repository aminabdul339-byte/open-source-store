import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';

const _local = 'http://127.0.0.1:8787';
const _emulator = 'http://10.0.2.2:8787';
const _prod = 'https://store.demo.hiobuy.com';

AppEnvironment _resolve({
  String env = '',
  String api = '',
  String site = '',
  String? saved,
  bool release = false,
  bool android = false,
}) => resolveEnvironment(
  envDefine: env,
  apiBaseUrl: api,
  siteOrigin: site,
  appName: '',
  savedName: saved,
  isRelease: release,
  isAndroid: android,
);

void main() {
  group('defaults', () {
    test('debug / profile default to local', () {
      final e = _resolve();
      expect(e.name, 'local');
      expect(e.apiBaseUrl, _local);
      expect(e.siteOrigin, _local);
      expect(e.isLocked, isFalse);
    });

    test('release defaults to prod', () {
      final e = _resolve(release: true);
      expect(e.name, 'prod');
      expect(e.apiBaseUrl, _prod);
      expect(e.siteOrigin, _prod);
    });

    test('app name is Hiobuy unless overridden', () {
      expect(_resolve().appName, 'Hiobuy');
      expect(
        resolveEnvironment(appName: 'Acme', isAndroid: false).appName,
        'Acme',
      );
    });

    test('the Android emulator reaches the host at 10.0.2.2', () {
      final e = _resolve(android: true);
      expect(e.apiBaseUrl, _emulator);
      expect(e.siteOrigin, _emulator);
      expect(_resolve(android: true, env: 'prod').apiBaseUrl, _prod);
    });
  });

  group('selection order', () {
    test('compile-time ENV wins over a saved choice and locks', () {
      final e = _resolve(env: 'prod', saved: 'local');
      expect(e.name, 'prod');
      expect(e.isLocked, isTrue);
      expect(e.lockedReason, contains('ENV=prod'));
    });

    test('an unknown ENV fails fast and names the known ones', () {
      expect(
        () => _resolve(env: 'staging'),
        throwsA(
          isA<EnvConfigException>().having(
            (e) => e.message,
            'message',
            allOf(contains('"staging"'), contains('local'), contains('prod')),
          ),
        ),
      );
    });

    test('the saved choice is used in debug / profile', () {
      final e = _resolve(saved: 'prod');
      expect(e.name, 'prod');
      expect(e.isLocked, isFalse);
    });

    test('the saved choice is ignored in release', () {
      expect(_resolve(saved: 'local', release: true).name, 'prod');
    });

    test('an unknown saved name falls back to the default', () {
      expect(_resolve(saved: 'gone').name, 'local');
    });
  });

  group('custom target', () {
    test('API_BASE_URL + SITE_ORIGIN give a locked custom environment', () {
      final e = _resolve(
        api: 'https://api.example.com',
        site: 'https://example.com',
        saved: 'prod',
      );
      expect(e.name, customEnvironmentName);
      expect(e.apiBaseUrl, 'https://api.example.com');
      expect(e.siteOrigin, 'https://example.com');
      expect(e.isLocked, isTrue);
    });

    test('both must be given', () {
      expect(() => _resolve(api: _local), throwsA(isA<EnvConfigException>()));
      expect(() => _resolve(site: _local), throwsA(isA<EnvConfigException>()));
    });

    test('not together with ENV, and absolute URLs only', () {
      expect(
        () => _resolve(env: 'prod', api: _local, site: _local),
        throwsA(isA<EnvConfigException>()),
      );
      expect(
        () => _resolve(api: 'localhost', site: 'localhost'),
        throwsA(isA<EnvConfigException>()),
      );
    });
  });

  group('release safety', () {
    test('ENV=local in release throws (http)', () {
      expect(
        () => _resolve(env: 'local', release: true),
        throwsA(
          isA<EnvConfigException>().having(
            (e) => e.message,
            'message',
            contains('https'),
          ),
        ),
      );
    });

    test('a custom http target in release throws, https is fine', () {
      expect(
        () => _resolve(
          api: 'https://a.example.com',
          site: 'http://a.example.com',
          release: true,
        ),
        throwsA(isA<EnvConfigException>()),
      );
      expect(
        _resolve(
          api: 'https://a.example.com',
          site: 'https://a.example.com',
          release: true,
        ).name,
        customEnvironmentName,
      );
    });

    test('every preset used by default in release is https', () {
      for (final android in [false, true]) {
        final e = _resolve(release: true, android: android);
        expect(Uri.parse(e.apiBaseUrl).scheme, 'https');
        expect(Uri.parse(e.siteOrigin).scheme, 'https');
      }
    });
  });

  test('the generated client paths come out under /api on the base URL', () {
    // dio joins baseUrl + '/api/auth/sign-in/email' (paths in lib/gen start
    // with /api), which must give the same shape locally and on prod.
    for (final e in [_resolve(), _resolve(release: true)]) {
      final url = Uri.parse(e.apiBaseUrl).resolve('/api/auth/sign-in/email');
      expect(url.path, '/api/auth/sign-in/email');
      expect(url.authority, Uri.parse(e.apiBaseUrl).authority);
    }
  });
}
