import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/l10n/locale_codes.dart';
import 'package:jiyun_app_client/core/l10n/locale_provider.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';

import '../../support/fake_adapter.dart';
import '../../support/prefs.dart';

Map<String, Object?> _item(
  String id, {
  String? parentId,
  Object? icon,
  String name = 'Name',
}) => {
  'id': id,
  'parentId': parentId,
  'name': name,
  'locale': 'en',
  'icon': icon,
  'keyword': 'kw-$id',
  'sortOrder': 1,
};

Map<String, Object?> _body(List<Map<String, Object?>> items) => {
  'data': {'items': items, 'total': items.length},
  'requestId': 'req_1',
};

void main() {
  test('content locale tags match what the server understands', () {
    expect(contentLocaleFor(const Locale('zh')), 'zh-CN');
    expect(contentLocaleFor(const Locale('pt')), 'pt-BR');
    for (final code in [
      'en',
      'ja',
      'ko',
      'es',
      'fr',
      'de',
      'ru',
      'pl',
      'ar',
      'it',
    ]) {
      expect(contentLocaleFor(Locale(code)), code);
    }
    // The site code `cn` is not matched by the server's category locale
    // lookup; the API client code is only for Accept-Language.
    expect(apiCodeFor(const Locale('zh')), 'cn');
  });

  group('productCategoriesProvider', () {
    late FakeHttpClientAdapter adapter;
    late ProviderContainer container;

    setUp(() async {
      adapter = FakeHttpClientAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))
        ..httpClientAdapter = adapter;
      container = ProviderContainer(
        overrides: [
          prefsProvider.overrideWithValue(await testPrefs()),
          dioProvider.overrideWithValue(dio),
        ],
      );
      addTearDown(container.dispose);
    });

    test(
      'maps items, keeps only http(s) image URLs, splits top level',
      () async {
        adapter.enqueue(
          FakeReply.json(
            _body([
              _item(
                'a',
                icon: {'type': 'url', 'value': 'https://img.example/a.jpg'},
              ),
              _item('b', icon: {'type': 'name', 'value': 'shirt'}),
              _item('c', icon: null),
              _item('d', icon: {'type': 'url', 'value': 'javascript:alert(1)'}),
              _item('e', parentId: 'a'),
            ]),
          ),
        );
        final all = await container.read(productCategoriesProvider.future);
        expect(all.map((c) => c.imageUrl), [
          'https://img.example/a.jpg',
          null,
          null,
          null,
          null,
        ]);
        expect(topLevelCategories(all).map((c) => c.id), ['a', 'b', 'c', 'd']);
        expect(all.first.keyword, 'kw-a');
        expect(adapter.last.path, '/api/products/categories');
        expect(adapter.last.queryParameters['locale'], 'en');
      },
    );

    test('refetches in the new language when the locale changes', () async {
      adapter
        ..enqueue(FakeReply.json(_body([_item('a', name: 'Electronics')])))
        ..enqueue(FakeReply.json(_body([_item('a', name: '电子产品')])));
      final first = await container.read(productCategoriesProvider.future);
      expect(first.single.name, 'Electronics');

      await container.read(localeProvider.notifier).set(const Locale('zh'));
      final second = await container.read(productCategoriesProvider.future);
      expect(second.single.name, '电子产品');
      expect(adapter.requests, hasLength(2));
      expect(adapter.last.queryParameters['locale'], 'zh-CN');
    });
  });
}
