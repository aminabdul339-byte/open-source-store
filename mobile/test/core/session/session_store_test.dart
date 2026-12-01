import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';

const _storage = FlutterSecureStorage();

SessionStore _store(String env) => SessionStore(_storage, environment: env);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each environment has its own slot', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await _store('local').write('local-token');
    await _store('prod').write('prod-token');

    expect(await _store('local').read(), 'local-token');
    expect(await _store('prod').read(), 'prod-token');
    expect(await _storage.read(key: 'session_token_prod'), 'prod-token');

    await _store('prod').clear();
    expect(await _store('prod').read(), isNull);
    expect(await _store('local').read(), 'local-token');
  });

  test('the legacy single key moves to local, once', () async {
    FlutterSecureStorage.setMockInitialValues({'session_token': 'old'});

    // Reading as prod must not hand it the local token...
    expect(await _store('prod').read(), isNull);
    // ...but the migration ran: it belongs to local now.
    expect(await _storage.read(key: 'session_token'), isNull);
    expect(await _store('local').read(), 'old');
    expect(await _storage.read(key: 'session_token_local'), 'old');
  });

  test('migration does not overwrite an existing local token', () async {
    FlutterSecureStorage.setMockInitialValues({
      'session_token': 'old',
      'session_token_local': 'newer',
    });
    expect(await _store('local').read(), 'newer');
    expect(await _storage.read(key: 'session_token'), isNull);
  });
}
