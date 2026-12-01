import '../core/session/session_provider.dart';

/// Path prefixes that need a signed-in customer (Home, Categories, Search,
/// Cart and Me are public); each feature that requires an account adds its
/// prefix here. `/messages`: `GET /api/notifications` needs a session.
/// `/search/image`: uploading the picture needs one (the results of an image
/// search are covered by [requiresSignIn]'s `img` rule). `/product`: the
/// product detail API needs one (the website sends guests to its login page
/// from there). `/shop`: so does the shop listing.
const protectedPathPrefixes = <String>[
  '/messages',
  '/search/image',
  '/product',
  '/shop',
  '/checkout',
  '/payment',
  '/member-center/wallet',
  '/member-center/wallet/top-up', // Includes bank transfer and submitted.
  '/member-center/addresses',
  '/member-center/favorites',
  '/member-center/history',
  '/member-center/profile',
  '/member-center/forwarding',
  '/member-center/warehouse',
  '/member-center/shipments',
  '/member-center/purchase-orders', // Includes the order detail.
];

const _authPaths = {'/login', '/register'};

bool requiresSignIn(
  String path, {
  List<String> protectedPrefixes = protectedPathPrefixes,
}) => protectedPrefixes.any(
  (prefix) => path == prefix || path.startsWith('$prefix/'),
);

/// Image-search results (`/search/results?img=`) call the signed-in-only
/// `search-by-image` endpoint; keyword results are public.
bool _isImageResults(Uri location) =>
    location.path == '/search/results' &&
    (location.queryParameters['img'] ?? '').isNotEmpty;

/// [from] if it is an in-app location (`/path?query`), else null. Never an
/// external URL, a scheme-relative `//host`, or a login / register loop.
String? safeFromPath(String? from) {
  if (from == null || from.isEmpty) return null;
  if (!from.startsWith('/') || from.startsWith('//')) return null;
  if (from.contains(r'\') || from.runes.any((rune) => rune < 0x20)) return null;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (_authPaths.contains(uri.path)) return null;
  return from;
}

/// go_router `redirect`: the sign-in gate (plan section 4).
///
/// - While the session is still loading nothing redirects (no flash).
/// - Signed out on a protected path: `/login?from=<location>`.
/// - Signed in on `/login` or `/register`: back to `from` when it is a safe
///   in-app path, else `/me`. This is also what leaves the login screen right
///   after a successful sign-in, and what sends a 401 (session cleared) on a
///   protected path to `/login`.
String? authRedirect({
  required SessionState session,
  required Uri location,
  List<String> protectedPrefixes = protectedPathPrefixes,
}) {
  if (session is SessionLoading) return null;
  final path = location.path;
  if (session is SignedIn) {
    if (_authPaths.contains(path)) {
      return safeFromPath(location.queryParameters['from']) ?? '/me';
    }
    return null;
  }
  if (requiresSignIn(path, protectedPrefixes: protectedPrefixes) ||
      _isImageResults(location)) {
    return Uri(
      path: '/login',
      queryParameters: {'from': location.toString()},
    ).toString();
  }
  return null;
}
