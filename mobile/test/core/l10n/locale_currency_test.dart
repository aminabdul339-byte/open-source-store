import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/currency/currency_provider.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';

import '../../support/prefs.dart';

Future<ProviderContainer> _container([
  Map<String, Object> data = const {},
]) async {
  final container = ProviderContainer(
    overrides: [prefsProvider.overrideWithValue(await testPrefs(data))],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('resolveInitialLocale', () {
    test('prefers the saved locale, then the device, then English', () {
      expect(
        resolveInitialLocale('ja', const Locale('de')),
        const Locale('ja'),
      );
      expect(
        resolveInitialLocale(null, const Locale('de', 'DE')),
        const Locale('de'),
      );
      expect(
        resolveInitialLocale('xx', const Locale('yy')),
        const Locale('en'),
      );
    });
  });

  test('locale changes are persisted and drive the API code', () async {
    final container = await _container({'locale': 'fr'});
    expect(container.read(localeProvider), const Locale('fr'));

    await container.read(localeProvider.notifier).set(const Locale('zh', 'CN'));
    expect(container.read(localeProvider), const Locale('zh'));
    expect(container.read(apiLocaleCodeProvider), 'cn');
    expect(container.read(prefsProvider).getString(PrefKeys.locale), 'zh');

    await expectLater(
      container.read(localeProvider.notifier).set(const Locale('xx')),
      throwsArgumentError,
    );
  });

  test('currency is persisted, validated and clearable', () async {
    final container = await _container();
    expect(container.read(currencyProvider), isNull);

    await container.read(currencyProvider.notifier).set('EUR');
    expect(container.read(currencyProvider), 'EUR');
    expect(container.read(prefsProvider).getString(PrefKeys.currency), 'EUR');

    await expectLater(
      container.read(currencyProvider.notifier).set('euro'),
      throwsArgumentError,
    );

    await container.read(currencyProvider.notifier).set(null);
    expect(container.read(currencyProvider), isNull);
    expect(
      container.read(prefsProvider).containsKey(PrefKeys.currency),
      isFalse,
    );
  });
}
