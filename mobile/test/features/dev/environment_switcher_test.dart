import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/app/restart.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/dev/environment_switcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/prefs.dart';
import '../../support/test_app.dart';

AppEnvironment _resolve(SharedPreferencesWithCache prefs, {String env = ''}) =>
    resolveEnvironment(
      envDefine: env,
      apiBaseUrl: '',
      siteOrigin: '',
      appName: '',
      savedName: prefs.getString(PrefKeys.environment),
      isRelease: false,
      isAndroid: false,
    );

class _Harness {
  _Harness(this.prefs, {this.enabled = true, this.lockedEnv = ''});

  final SharedPreferencesWithCache prefs;
  final bool enabled;
  final String lockedEnv;
  final messages = <String>[];

  Widget build() => RestartHost(
    notify: messages.add,
    // Like main's buildApp: the environment is re-resolved on every restart.
    builder: (_) => ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        appEnvironmentProvider.overrideWithValue(
          _resolve(prefs, env: lockedEnv),
        ),
        devToolsEnabledProvider.overrideWithValue(enabled),
        appVersionLabelProvider.overrideWith((ref) async => 'v1.2.3+45'),
      ],
      child: testApp(const Scaffold(body: Center(child: EnvironmentFooter()))),
    ),
  );
}

// flutter test defaults to Android, whose emulator host differs from iOS's.
final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('footer shows environment, host and version', (tester) async {
    final h = _Harness(await testPrefs());
    await tester.pumpWidget(h.build());
    await tester.pumpAndSettle();

    expect(find.text('local · 127.0.0.1:8787 · v1.2.3+45'), findsOneWidget);
  }, variant: _ios);

  testWidgets('absent when the release flag is simulated', (tester) async {
    final h = _Harness(await testPrefs(), enabled: false);
    await tester.pumpWidget(h.build());
    await tester.pumpAndSettle();

    expect(find.byType(InkWell), findsNothing);
    expect(find.textContaining('127.0.0.1'), findsNothing);
  }, variant: _ios);

  testWidgets('the sheet lists environments with the current one checked', (
    tester,
  ) async {
    final h = _Harness(await testPrefs());
    await tester.pumpWidget(h.build());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EnvironmentFooter));
    await tester.pumpAndSettle();

    expect(find.text('API environment'), findsOneWidget);
    expect(find.text('local'), findsOneWidget);
    expect(find.text('prod'), findsOneWidget);
    expect(find.text('http://127.0.0.1:8787/api'), findsOneWidget);
    expect(find.text('https://store.demo.hiobuy.com/api'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('env-local')),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
  }, variant: _ios);

  testWidgets('picking another environment saves it and restarts the app', (
    tester,
  ) async {
    const storage = FlutterSecureStorage();
    FlutterSecureStorage.setMockInitialValues({
      'session_token_local': 'local-token',
      'me_cache_local': '{}',
      'session_token_prod': 'prod-token',
    });
    final prefs = await testPrefs();
    final h = _Harness(prefs);
    await tester.pumpWidget(h.build());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EnvironmentFooter));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('env-prod')));
    await tester.pumpAndSettle();

    expect(prefs.getString(PrefKeys.environment), 'prod');
    expect(await storage.read(key: 'me_cache_local'), isNull);
    expect(await storage.read(key: 'session_token_local'), 'local-token');
    expect(await storage.read(key: 'session_token_prod'), 'prod-token');
    // New tree, new environment, sheet gone.
    expect(
      find.text('prod · store.demo.hiobuy.com · v1.2.3+45'),
      findsOneWidget,
    );
    expect(find.text('API environment'), findsNothing);
    expect(h.messages, ['Switched to prod (store.demo.hiobuy.com)']);
  }, variant: _ios);

  testWidgets('a compile-time ENV is shown locked and cannot be changed', (
    tester,
  ) async {
    final prefs = await testPrefs();
    final h = _Harness(prefs, lockedEnv: 'prod');
    await tester.pumpWidget(h.build());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EnvironmentFooter));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Locked: --dart-define=ENV=prod'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('env-local')));
    await tester.pumpAndSettle();

    expect(prefs.getString(PrefKeys.environment), isNull);
    expect(find.text('API environment'), findsOneWidget);
    expect(h.messages, isEmpty);
  }, variant: _ios);
}
