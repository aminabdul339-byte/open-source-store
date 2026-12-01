import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/session/session_provider.dart';

/// Where leaving the top-up flow goes when there is nothing to pop to: the
/// purchase order or shipment checkout it started from (the site's
/// `?purchase=` / `?checkout=`; a purchase order wins when both are given),
/// else Me.
String topUpOrigin({String? purchase, String? checkout}) {
  if (purchase != null && purchase.isNotEmpty) {
    return PurchasePaymentRoute(orderId: purchase).location;
  }
  if (checkout != null && checkout.isNotEmpty) {
    return ShipmentCheckoutRoute(id: checkout).location;
  }
  return const MeRoute().location;
}

void leaveTopUp(
  BuildContext context, {
  String? purchase,
  String? checkout,
  bool refresh = false,
}) {
  final router = GoRouter.of(context);
  if (router.canPop()) {
    router.pop(refresh);
  } else {
    router.go(topUpOrigin(purchase: purchase, checkout: checkout));
  }
}

/// The router gates direct links. A pushed route also needs to react to the
/// session expiring while the page is open.
class TopUpSession extends ConsumerWidget {
  const TopUpSession({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session is SignedIn) {
      return KeyedSubtree(key: ObjectKey(session), child: child);
    }
    if (session is SignedOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted &&
            ModalRoute.of(context)?.isCurrent == true &&
            ref.read(sessionProvider) is SignedOut) {
          LoginRoute(from: location).go(context);
        }
      });
    }
    return const Scaffold();
  }
}
