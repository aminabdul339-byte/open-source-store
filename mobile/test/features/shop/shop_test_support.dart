import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/shop/data/shop_query.dart';
import 'package:jiyun_app_client/features/shop/data/shop_repository.dart';

import '../../support/fakes.dart';
import '../home/home_test_support.dart';

/// A 1688 shop's query as the page builds it for [keyword].
ShopQuery shopQuery({
  String platform = '1688',
  String listingShopId = 'shop-1',
  String keyword = '',
  String language = 'en',
}) => ShopQuery(
  platform: platform,
  listingShopId: listingShopId,
  keyword: keyword,
  language: language,
);

SearchProduct shopProduct(int n, {String channel = '1688', int? cents}) =>
    SearchProduct(
      id: 'p$n',
      channel: channel,
      title: 'Shop shoe $n',
      priceCnyCents: cents ?? 12345,
    );

ProductSearchPage shopPage(int start, int count, {bool hasMore = true}) =>
    ProductSearchPage(
      items: [for (var i = 0; i < count; i++) shopProduct(start + i)],
      hasMore: hasMore,
    );

/// Answers shop requests from queued completers (like the search fake) and
/// keeps the subscription state of one shop.
class FakeShopRepository implements ShopRepository {
  final requests = <({ShopQuery query, int page})>[];
  final _waiting = <String, Completer<ProductSearchPage>>{};

  /// Subscription id of the shop (null: not subscribed).
  String? subscription;
  Object? statusError;
  Object? subscribeError;
  Completer<void>? gate;
  final calls = <String>[];

  static String _key(ShopQuery q, int page) =>
      '${q.channel}|${q.listingShopId}|${q.keyword}|$page';

  Completer<ProductSearchPage> _slot(ShopQuery q, int page) =>
      _waiting[_key(q, page)] ??= (Completer<ProductSearchPage>()
        ..future.ignore());

  void complete(ShopQuery q, int page, ProductSearchPage result) =>
      _slot(q, page).complete(result);

  void fail(ShopQuery q, int page, Object error) =>
      _slot(q, page).completeError(error);

  void forget(ShopQuery q, int page) => _waiting.remove(_key(q, page));

  @override
  Future<ProductSearchPage> products(ShopQuery query, int page) {
    if (!query.browsable) {
      return Future.value(const ProductSearchPage(items: [], hasMore: false));
    }
    requests.add((query: query, page: page));
    return _slot(query, page).future;
  }

  @override
  Future<String?> subscriptionId(String channel, String shopId) async {
    calls.add('status $channel:$shopId');
    final error = statusError;
    if (error != null) throw error;
    return subscription;
  }

  @override
  Future<String> subscribe(
    String channel,
    String shopId, {
    String? name,
    String? url,
  }) async {
    calls.add('subscribe $channel:$shopId name=$name url=$url');
    await gate?.future;
    final error = subscribeError;
    if (error != null) throw error;
    return subscription = 'sub-1';
  }

  @override
  Future<void> unsubscribe(String id) async {
    calls.add('unsubscribe $id');
    await gate?.future;
    final error = subscribeError;
    if (error != null) throw error;
    subscription = null;
  }
}

/// The app starting on a shop [route], with the shop repository faked.
class ShopFixture {
  ShopFixture({
    this.route = '/shop?platform=1688&shop_id=shop-1&shop_name=Fleet%20Runner%20Factory%20Store',
    this.token = 'tok',
    this.locale = 'en',
    this.siteOrigin,
    FakeShopRepository? repository,
    this.extraOverrides = const [],
  }) : repository = repository ?? FakeShopRepository();

  final String route;
  final String? token;
  final String locale;
  final String? siteOrigin;
  final FakeShopRepository repository;
  final List<Override> extraOverrides;
  late final HomeFixture home;

  RecordingToaster get toaster => home.toaster;

  Future<Widget> app(WidgetTester tester) async {
    usePhoneSurface(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = route;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    home = HomeFixture(
      token: token,
      locale: locale,
      siteOrigin: siteOrigin ?? testSiteOrigin,
      extraOverrides: <Override>[
        shopRepositoryProvider.overrideWithValue(repository),
        ...extraOverrides,
      ],
    );
    return home.app();
  }
}
