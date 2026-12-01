import 'package:flutter/foundation.dart';

/// Marketplace channel of a `platform` query value, like the website's
/// `procurementChannel`: trimmed, lower case, one of `1688`, `taobao`,
/// `weidian`; null for anything else.
String? shopChannel(String? platform) {
  final value = (platform ?? '').trim().toLowerCase();
  return const {'1688', 'taobao', 'weidian'}.contains(value) ? value : null;
}

/// Which shop's products a page lists: the platform, the id the listing API
/// takes, the in-shop keyword and the content language.
///
/// The website's `procurementShopBrowsable`: only 1688 and Weidian shops have
/// a listing API; any other query (Taobao, unknown platform, no id) is an
/// empty list without a request.
@immutable
class ShopQuery {
  const ShopQuery({
    required this.platform,
    required this.listingShopId,
    this.keyword = '',
    required this.language,
  });

  /// The `platform` value as given by the route.
  final String platform;

  /// `listing_shop_id`, else `shop_id` (1688: `seller_open_id`; Weidian:
  /// `shop_id`).
  final String listingShopId;

  /// Trimmed text of the in-shop search; empty lists every product.
  final String keyword;
  final String language;

  static const pageSize = 20;

  String? get channel => shopChannel(platform);

  bool get browsable {
    final c = channel;
    return (c == '1688' || c == 'weidian') && listingShopId.isNotEmpty;
  }

  ShopQuery withKeyword(String value) => ShopQuery(
    platform: platform,
    listingShopId: listingShopId,
    keyword: value.trim(),
    language: language,
  );

  @override
  bool operator ==(Object other) =>
      other is ShopQuery &&
      other.platform == platform &&
      other.listingShopId == listingShopId &&
      other.keyword == keyword &&
      other.language == language;

  @override
  int get hashCode => Object.hash(platform, listingShopId, keyword, language);
}

/// A shop for subscribing: [shopId] is the id the page was opened with (not
/// the listing id), [listingShopId] only goes into the saved link.
@immutable
class ShopKey {
  const ShopKey({
    required this.platform,
    required this.shopId,
    this.name = '',
    this.listingShopId = '',
  });

  final String platform;
  final String shopId;
  final String name;
  final String listingShopId;

  String? get channel => shopChannel(platform);

  /// Display name saved with the subscription: trimmed, 200 characters at
  /// most, null when blank (website `details.name.trim().slice(0, 200)`).
  String? get savedName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed;
  }

  /// The shop page's link on the website (`procurementShopPath`), saved with
  /// the subscription.
  Uri link(String siteOrigin) => Uri.parse(siteOrigin).replace(
    path: '/shop',
    queryParameters: {
      'platform': channel ?? platform,
      'shop_id': shopId,
      if (listingShopId.isNotEmpty && listingShopId != shopId)
        'listing_shop_id': listingShopId,
    },
  );

  @override
  bool operator ==(Object other) =>
      other is ShopKey &&
      other.platform == platform &&
      other.shopId == shopId &&
      other.name == name &&
      other.listingShopId == listingShopId;

  @override
  int get hashCode => Object.hash(platform, shopId, name, listingShopId);
}
