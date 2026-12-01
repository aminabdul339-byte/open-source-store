@Tags(['live'])
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/product/data/product_repository.dart';
import 'package:jiyun_app_client/features/product/data/product_request.dart';
import 'package:jiyun_app_client/features/product/data/sku_catalog.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';

import '../../support/fakes.dart';
import '../../support/prefs.dart';

const _origin = 'http://127.0.0.1:8787';
const _local = AppEnvironment(
  name: 'local',
  apiBaseUrl: _origin,
  siteOrigin: _origin,
);

/// Product detail and add to cart against a real local API (never
/// production), with a throwaway local account:
///
///     API_SMOKE=1 fvm flutter test test/features/product/live_product_smoke_test.dart
void main() {
  final enabled = Platform.environment['API_SMOKE'] == '1';

  test(
    'detail parses, add to cart raises the count',
    () async {
      final dio = Dio(
        BaseOptions(
          baseUrl: _origin,
          headers: {'Origin': _origin},
          validateStatus: (_) => true,
        ),
      );
      final email =
          'smoke${DateTime.now().millisecondsSinceEpoch}@example.test';
      const password = 'Smoke-pass-12345';
      await dio.post<Object?>(
        '/api/auth/sign-up/email',
        data: {'email': email, 'password': password, 'name': 'Smoke'},
      );
      final mailbox = await dio.get<Map<String, Object?>>(
        '/api/dev/mailbox',
        queryParameters: {'email': email},
      );
      final mails = (mailbox.data!['data']! as List)
          .cast<Map<String, Object?>>();
      final verify = mails.firstWhere((m) => m['kind'] == 'verification');
      await dio.getUri<Object?>(Uri.parse(verify['url']! as String));
      final signIn = await dio.post<Object?>(
        '/api/auth/sign-in/email',
        data: {'email': email, 'password': password},
      );
      final token = signIn.headers.value('set-auth-token');
      expect(token, isNotNull, reason: 'sign-in must return set-auth-token');

      final c = ProviderContainer(
        overrides: [
          appEnvironmentProvider.overrideWithValue(_local),
          sessionStoreProvider.overrideWithValue(
            memorySessionStore(token: token),
          ),
          prefsProvider.overrideWithValue(await testPrefs()),
        ],
      );
      addTearDown(c.dispose);

      final page = await c
          .read(searchRepositoryProvider)
          .searchKeyword(
            const SearchQuery(keyword: 'shoes', language: 'en'),
            1,
          );
      expect(page.items, isNotEmpty);
      final item = page.items.first;

      final repository = c.read(productRepositoryProvider);
      final product = await repository.fetch(
        ProductRequest.fromRoute(
          channel: item.channel,
          id: item.id,
          language: 'en',
        ),
      );
      expect(product.id, item.id);
      expect(product.title, isNotEmpty);
      final catalog = SkuCatalog.fromProduct(product);
      final selection = SkuSelection.initial(catalog);
      stdout.writeln(
        'product ${product.channel}/${product.id}: ${product.variants.length} '
        'SKUs, ${catalog.groups.length} groups, '
        'video=${product.mainVideo != null}, tiers=${product.priceTiers.length}',
      );

      final before = await repository.cartCount();
      if (selection.sku != null) {
        await repository.addToCart(
          channel: product.channel,
          productId: product.id,
          skuId: selection.sku!.skuId,
          quantity: selection.quantity,
        );
        expect(await repository.cartCount(), before + 1);
      }
    },
    skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`',
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
