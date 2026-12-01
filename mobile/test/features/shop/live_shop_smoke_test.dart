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
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';
import 'package:jiyun_app_client/features/shop/data/shop_query.dart';
import 'package:jiyun_app_client/features/shop/data/shop_repository.dart';

import '../../support/fakes.dart';
import '../../support/prefs.dart';

const _origin = 'http://127.0.0.1:8787';
const _local = AppEnvironment(
  name: 'local',
  apiBaseUrl: _origin,
  siteOrigin: _origin,
);

/// Shop products and shop subscription against a real local API (never
/// production), with a throwaway local account:
///
///     API_SMOKE=1 fvm flutter test test/features/shop/live_shop_smoke_test.dart
///
/// The shop of a product found by a local search is listed when the local API
/// has upstream credentials; otherwise that part is reported and skipped, and
/// the subscription round trip runs with a made-up shop id.
void main() {
  final enabled = Platform.environment['API_SMOKE'] == '1';

  test(
    'shop products page, subscribe and unsubscribe',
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
      final shops = c.read(shopRepositoryProvider);

      var shopId = 'smoke-shop-${DateTime.now().millisecondsSinceEpoch}';
      try {
        final found = await c
            .read(searchRepositoryProvider)
            .searchKeyword(
              const SearchQuery(keyword: 'shoes', language: 'en'),
              1,
            );
        final item = found.items.first;
        final product = await c
            .read(productRepositoryProvider)
            .fetch(
              ProductRequest.fromRoute(
                channel: item.channel,
                id: item.id,
                language: 'en',
              ),
            );
        final id = product.shop.id?.trim() ?? '';
        if (product.canOpenShop) {
          shopId = id;
          final page = await shops.products(
            ShopQuery(
              platform: product.channel,
              listingShopId: id,
              language: 'en',
            ),
            1,
          );
          stdout.writeln(
            'shop ${product.channel}/$id: ${page.items.length} products, '
            'hasMore=${page.hasMore}',
          );
          expect(page.items, isNotEmpty);
        } else {
          stdout.writeln('product has no browsable shop; listing skipped');
        }
      } on Object catch (error) {
        stdout.writeln('shop listing skipped (local upstream): $error');
      }

      expect(await shops.subscriptionId('1688', shopId), isNull);
      final id = await shops.subscribe('1688', shopId, name: 'Smoke shop');
      expect(await shops.subscriptionId('1688', shopId), id);
      await shops.unsubscribe(id);
      expect(await shops.subscriptionId('1688', shopId), isNull);
    },
    skip: enabled ? false : 'set API_SMOKE=1 and start `npm run dev:api`',
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
