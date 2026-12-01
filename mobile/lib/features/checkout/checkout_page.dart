import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/external_actions.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../cart/cart_badge_provider.dart';
import '../cart/data/cart_controller.dart';
import 'data/checkout_draft.dart';
import 'data/checkout_repository.dart';
import 'widgets/checkout_footer.dart';
import 'widgets/checkout_shop_card.dart';
import 'widgets/product_remark_sheet.dart';

class CheckoutPage extends ConsumerWidget {
  const CheckoutPage({super.key, required this.draftId});

  final String draftId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final draft = ref.watch(checkoutDraftStoreProvider);
    if (session is SignedIn && draft != null && draft.id == draftId) {
      return _OrderCheckout(key: ValueKey(draft.id), draft: draft);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      switch (ref.read(sessionProvider)) {
        case SignedIn():
          // As on the site, a URL without its local draft returns to Cart.
          final current = ref.read(checkoutDraftStoreProvider);
          if (current?.id != draftId) const CartRoute().go(context);
        case SignedOut():
          LoginRoute(from: CheckoutRoute(draft: draftId).location).go(context);
        case SessionLoading():
          break;
      }
    });
    return const _CheckoutFrame(
      body: CheckoutSkeleton(),
      footer: CheckoutFooterSkeleton(),
    );
  }
}

class _OrderCheckout extends ConsumerStatefulWidget {
  const _OrderCheckout({super.key, required this.draft});

  final CheckoutDraft draft;

  @override
  ConsumerState<_OrderCheckout> createState() => _OrderCheckoutState();
}

class _OrderCheckoutState extends ConsumerState<_OrderCheckout> {
  Timer? _expiry;
  AsyncValue<void> _loadState = const AsyncLoading();
  bool _busy = false;
  bool _agreed = false;
  int _attention = 0;

  CheckoutDraft get _draft => widget.draft;
  CheckoutQuote get _quote => _draft.quote;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  void _refreshCart() {
    ref.invalidate(cartControllerProvider);
    ref.invalidate(cartItemCountProvider);
  }

  void _expire() {
    if (!mounted) return;
    if (_draft.grouped) _refreshCart();
    // go also dismisses any remark sheet or agreement opened over Checkout.
    context.go(_draft.source);
  }

  bool _isCurrent(CheckoutDraft draft) =>
      mounted && identical(ref.read(checkoutDraftStoreProvider), draft);

  void _openLogin() =>
      LoginRoute(from: CheckoutRoute(draft: _draft.id).location).go(context);

  Future<void> _load() async {
    _expiry?.cancel();
    setState(() => _loadState = const AsyncLoading());
    final draft = _draft;
    try {
      final orders = draft.attempted
          ? await ref.read(checkoutRepositoryProvider).recover(draft)
          : null;
      if (!_isCurrent(draft)) return;
      if (orders != null) {
        _complete(orders);
        return;
      }
      final expiresAt = _quote.expiresAt;
      if (expiresAt != null) {
        final remaining = expiresAt.difference(DateTime.now());
        if (remaining <= Duration.zero) {
          _expire();
          return;
        }
        _expiry = Timer(remaining, _expire);
      }
      setState(() => _loadState = const AsyncData(null));
    } on ApiFailure catch (failure, stack) {
      if (!_isCurrent(draft)) return;
      if (failure is UnauthorizedFailure) {
        _openLogin();
      } else {
        setState(() => _loadState = AsyncError(failure, stack));
      }
    }
  }

  Future<void> _openNotes(CheckoutLine line) async {
    final draft = _draft;
    final note = await showAppBottomSheet<CheckoutRemark>(
      context,
      showHandle: false,
      builder: (context) => ProductRemarkSheet(
        line: line,
        initial: draft.remarks[line],
        readOnly: draft.attempted,
        allowPhotos: draft.manual == null,
      ),
    );
    if (note == null || !_isCurrent(draft) || _busy) return;
    setState(() {
      if (draft.manual == null) {
        draft.remarks[line] = note;
      } else {
        draft.saveManualNote(line, note);
      }
    });
  }

  void _openProduct(CheckoutShop shop, CheckoutLine line) {
    if (_busy) return;
    final item = line.item;
    final productId = item?.productId;
    if (productId != null) {
      unawaited(
        ProductRoute(channel: shop.platform, id: productId).push<void>(context),
      );
    } else if (Uri.tryParse(item?.externalUrl ?? '') case final Uri url
        when url.scheme == 'http' || url.scheme == 'https') {
      unawaited(ref.read(externalUrlOpenerProvider)(url));
    }
  }

  void _complete(List<String> orders) {
    _refreshCart();
    if (orders.length == 1) {
      PurchasePaymentRoute(orderId: orders.single).pushReplacement(context);
    } else {
      // As on the site, several orders land in the pending payment list.
      const PurchaseOrdersRoute(status: 'awaiting_payment').go(context);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_agreed) {
      setState(() => _attention++);
      ref
          .read(toasterProvider)
          .error('Please read and agree to the purchasing agent terms'.tr());
      return;
    }
    final expiresAt = _quote.expiresAt;
    if (expiresAt != null && !expiresAt.isAfter(DateTime.now())) {
      _expire();
      return;
    }
    final draft = _draft;
    final manual = draft.manual != null;
    final items = draft.grouped || manual
        ? null
        : purchaseOrderRemarkItems(draft);
    final cartRemarks = draft.grouped ? cartCheckoutRemarks(draft) : null;
    if (!manual && cartRemarks == null && items == null) {
      ref
          .read(toasterProvider)
          .error('You can attach up to 20 images in one order'.tr());
      return;
    }
    final repository = ref.read(checkoutRepositoryProvider);
    _expiry?.cancel();
    setState(() => _busy = true);
    draft.attempted = true;
    try {
      final orders = draft.grouped
          ? await repository.submitCart(draft, cartRemarks!)
          : [
              manual
                  ? await repository.submitManual(draft)
                  : await repository.submitProduct(draft, items!),
            ];
      if (_isCurrent(draft)) _complete(orders);
    } on ApiFailure catch (failure) {
      if (!_isCurrent(draft)) return;
      if (failure is UnauthorizedFailure) {
        _openLogin();
        return;
      }
      ref.read(toasterProvider).error(failure.message);
      if (failure case ServerFailure(code: 'CART_PREVIEW_EXPIRED')) {
        _expire();
        return;
      }
      await _load();
      // For uncertain responses, keep the same options even if lookup is 404.
      if (_loadState.hasValue &&
          failure is ServerFailure &&
          (failure.statusCode == 400 || failure.statusCode == 422)) {
        draft.attempted = false;
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: _CheckoutFrame(
        onBack: () {
          if (!_busy) popOrGo(context, _draft.source);
        },
        body: switch (_loadState) {
          AsyncError(:final error) => ErrorState(
            failure: error as ApiFailure,
            onRetry: () => unawaited(_load()),
          ),
          AsyncData() => ListView.separated(
            padding: EdgeInsetsDirectional.fromSTEB(12.w, 12.w, 12.w, 16.w),
            itemCount: _quote.shops.length,
            separatorBuilder: (context, index) => SizedBox(height: 12.w),
            itemBuilder: (context, index) {
              final shop = _quote.shops[index];
              return CheckoutShopCard(
                shop: shop,
                quote: _quote,
                remarks: _draft.remarks,
                onNotes: _busy ? null : (line) => unawaited(_openNotes(line)),
                onProduct: (line) => _openProduct(shop, line),
              );
            },
          ),
          _ => const CheckoutSkeleton(),
        },
        footer: switch (_loadState) {
          AsyncData() => CheckoutFooter(
            agreed: _agreed,
            attention: _attention,
            total: _quote.format(_quote.totalCents),
            busy: _busy,
            onSubmit: () => unawaited(_submit()),
            onAgree: () => setState(() {
              _agreed = !_agreed;
              if (_agreed) _attention = 0;
            }),
          ),
          AsyncLoading() => const CheckoutFooterSkeleton(),
          _ => null,
        },
      ),
    );
  }
}

class _CheckoutFrame extends StatelessWidget {
  const _CheckoutFrame({required this.body, this.footer, this.onBack});

  final Widget body;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.pageBackground,
    body: Column(
      children: [
        AppHeader(title: 'Confirm Order'.tr(), onBack: onBack),
        Expanded(child: body),
        ?footer,
      ],
    ),
  );
}
