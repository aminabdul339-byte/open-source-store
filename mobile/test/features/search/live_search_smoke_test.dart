@Tags(['live'])
library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';

import '../../support/fakes.dart';
import '../../support/prefs.dart';

const _local = AppEnvironment(
  name: 'local',
  apiBaseUrl: 'http://127.0.0.1:8787',
  siteOrigin: 'http://127.0.0.1:8787',
);

/// Keyword search against a real local API (never production). Local search
/// needs upstream HioBuy credentials; without them the API answers with an
/// error and this test reports it instead of failing the suite:
///
///     API_SMOKE=1 fvm flutter test test/features/search/live_search_smoke_test.dart
void main() {
  final enabled = Platform.environment['API_SMOKE'] == '1';

  test('POST /api/products/search returns and parses one page', () async {
    final c = ProviderContainer(
      overrides: [
        appEnvironmentProvider.overrideWithValue(_local),
        sessionStoreProvider.overrideWithValue(memorySessionStore()),
        prefsProvider.overrideWithValue(await testPrefs()),
      ],
    );
    addTearDown(c.dispose);
    final page = await c
        .read(searchRepositoryProvider)
        .searchKeyword(const SearchQuery(keyword: 'shoes', language: 'en'), 1);
    for (final item in page.items) {
      expect(item.id, isNotEmpty);
    }
  }, skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`');
}
