/// The website's `slugifyProductTitleForPath` (`src/lib/utils.ts`): NFKC
/// lower-cased title, apostrophes dropped, every run of non-letters /
/// non-digits becomes `-`, trimmed of `-`.
String slugifyProductTitle(String title) {
  // Dart has no NFKC normaliser in core; the fullwidth forms that matter for
  // URLs (letters, digits, space) are folded by hand.
  final folded = StringBuffer();
  for (final rune in title.runes) {
    if (rune >= 0xFF01 && rune <= 0xFF5E) {
      folded.writeCharCode(rune - 0xFEE0);
    } else if (rune == 0x3000) {
      folded.write(' ');
    } else {
      folded.writeCharCode(rune);
    }
  }
  return folded
      .toString()
      .toLowerCase()
      .replaceAll(RegExp('[\'’‘]'), '')
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

/// The website's `purchaseProductHref`: `/product/<channel>/<slug>/<id>`
/// (no slug segment when the title has no letters or digits).
String productPath(String channel, String id, [String title = '']) {
  final slug = slugifyProductTitle(title);
  return '/product/$channel/'
      '${slug.isEmpty ? '' : '${Uri.encodeComponent(slug)}/'}'
      '${Uri.encodeComponent(id)}';
}

/// The product's web URL: [siteOrigin] + [productPath]. [inviteId] (the
/// signed-in customer's id) becomes `invite_id`, like the website's
/// `getGoodsShareLink`.
String productShareUrl({
  required String siteOrigin,
  required String channel,
  required String id,
  required String title,
  String? inviteId,
}) {
  final origin = siteOrigin.endsWith('/')
      ? siteOrigin.substring(0, siteOrigin.length - 1)
      : siteOrigin;
  final uri = Uri.parse('$origin${productPath(channel, id, title)}');
  return (inviteId == null || inviteId.isEmpty
          ? uri
          : uri.replace(
              queryParameters: {...uri.queryParameters, 'invite_id': inviteId},
            ))
      .toString();
}

/// The title as shared: cut to about 80 characters.
String productShareTitle(String title) {
  final runes = title.trim().runes.toList();
  return runes.length > 80
      ? '${String.fromCharCodes(runes.take(80)).trimRight()}…'
      : String.fromCharCodes(runes);
}

/// Text handed to the share targets: the shared title, a newline and the URL
/// (canvas note, "Share sheet").
String productShareText(String title, String url) =>
    '${productShareTitle(title)}\n$url';

/// Web share URLs per target (spaces as `%20`, which every target accepts).
Uri _share(String host, String path, Map<String, String> params) => Uri(
  scheme: 'https',
  host: host,
  path: path,
  query: params.entries
      .map(
        (e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
      )
      .join('&'),
);

Uri whatsAppShareUri(String text) => _share('wa.me', '/', {'text': text});

Uri xShareUri({required String text, required String url}) =>
    _share('x.com', '/intent/post', {'text': text, 'url': url});

Uri facebookShareUri(String url) =>
    _share('www.facebook.com', '/sharer/sharer.php', {'u': url});

Uri telegramShareUri({required String url, required String text}) =>
    _share('t.me', '/share/url', {'url': url, 'text': text});
