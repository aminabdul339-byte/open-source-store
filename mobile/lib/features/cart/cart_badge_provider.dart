import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/api/no_retry.dart';
import '../../core/session/session_provider.dart';
import '../product/data/product_repository.dart';

part 'cart_badge_provider.g.dart';

/// `GET /api/cart/count` -> `total` (cart lines plus manual entries), the
/// number the website's cart badge shows. Zero while signed out. Pages that
/// change the cart call `ref.invalidate(cartItemCount)`.
@Riverpod(keepAlive: true, retry: noRetry)
Future<int> cartItemCount(Ref ref) async {
  if (ref.watch(sessionProvider) is! SignedIn) return 0;
  return ref.watch(productRepositoryProvider).cartCount();
}

/// Number of items in the cart for the tab-bar badge; null or 0 hides it. A
/// failed or pending count shows no badge.
@riverpod
int? cartBadgeCount(Ref ref) => ref.watch(cartItemCountProvider).value;
