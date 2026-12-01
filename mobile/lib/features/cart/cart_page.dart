import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/currency/display_price.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/external_actions.dart';
import '../../core/ui/toaster.dart';
import '../../shared/list/refresh_header.dart';
import '../../shared/widgets/app_confirm_dialog.dart';
import '../../shared/widgets/app_spinner.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../checkout/data/checkout_draft.dart';
import '../checkout/data/checkout_repository.dart';
import 'data/cart_controller.dart';
import 'data/cart_models.dart';
import 'widgets/cart_footer.dart';
import 'widgets/cart_shop_card.dart';
import 'widgets/quantity_dialog.dart';

/// The Cart tab, as the website's cart page on a phone
/// (`src/app/(site)/(storefront)/cart/page-client.tsx`): shop cards with
/// quantity steppers, an Edit mode that deletes the selected lines, and a bar
/// with the selected goods total.
class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: switch (session) {
        // The website sends guests to its login page; the app keeps the tab
        // public and offers the same entry.
        SignedOut() => const _SignedOutCart(),
        // The state is dropped with the session (selection, edit mode).
        SignedIn(:final token) => _CartView(key: ValueKey(token)),
        SessionLoading() => const _CartFrame(
          header: _CartHeader(loading: true),
          body: _CartSkeleton(),
        ),
      },
    );
  }
}

class _CartFrame extends StatelessWidget {
  const _CartFrame({required this.header, required this.body, this.footer});

  final Widget header;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        header,
        Expanded(child: body),
        ?footer,
      ],
    );
  }
}

class _CartHeader extends StatelessWidget {
  const _CartHeader({
    this.count,
    this.loading = false,
    this.onEdit,
    this.editing = false,
  });

  /// Lines that can be bought; null hides the "(N)".
  final int? count;
  final bool loading;
  final VoidCallback? onEdit;
  final bool editing;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 10, 16.w, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Cart'.tr(),
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(width: 8.w),
              if (loading)
                SkeletonBox(width: 28, height: 14, radius: 4)
              else if (count != null)
                Text(
                  '($count)',
                  style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
                ),
              const Spacer(),
              if (onEdit != null)
                Semantics(
                  button: true,
                  label: editing ? 'Done'.tr() : 'Edit'.tr(),
                  excludeSemantics: true,
                  onTap: onEdit,
                  child: GestureDetector(
                    onTap: onEdit,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          editing ? 'Done'.tr() : 'Edit'.tr(),
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartSkeleton extends StatelessWidget {
  const _CartSkeleton();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 16.w),
    child: const CartListSkeleton(),
  );
}

class _SignedOutCart extends ConsumerWidget {
  const _SignedOutCart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CartFrame(
      header: const _CartHeader(),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Center(
          child: EmptyState(
            illustration: EmptyIllustration.cart,
            style: EmptyStateStyle.cart,
            caption: 'Your cart is empty!'.tr(),
            actionLabel: 'Login'.tr(),
            onAction: () =>
                unawaited(const LoginRoute(from: '/cart').push<void>(context)),
          ),
        ),
      ),
    );
  }
}

class _CartView extends ConsumerStatefulWidget {
  const _CartView({super.key});

  @override
  ConsumerState<_CartView> createState() => _CartViewState();
}

class _CartViewState extends ConsumerState<_CartView> {
  /// Selected line ids. The website selects nothing by default.
  final Set<String> _selected = {};

  /// Quantities being sent, shown until the server answers.
  final Map<String, int> _pendingQuantities = {};
  bool _editMode = false;
  bool _busy = false;
  bool _deleting = false;
  bool _previewing = false;

  List<CartLine> _lines(List<CartShop> shops) => [
    for (final shop in shops) ...shop.lines,
  ];

  /// Lines that can be bought: the website's `allSkuIds`.
  List<CartLine> _available(List<CartShop> shops) => [
    for (final line in _lines(shops))
      if (!line.unavailable) line,
  ];

  List<String> _selectedIds(List<CartShop> shops) => [
    for (final line in _available(shops))
      if (_selected.contains(line.id)) line.id,
  ];

  void _toggleAll(List<CartShop> shops, {required bool checked}) {
    setState(() {
      for (final line in _available(shops)) {
        if (checked) {
          _selected.add(line.id);
        } else {
          _selected.remove(line.id);
        }
      }
    });
  }

  /// A manual entry is selected as a whole (the website's `toggleSku`).
  void _toggleLine(List<CartShop> shops, CartLine line) {
    final checked = !_selected.contains(line.id);
    final ids = line.isManual
        ? [
            for (final other in _lines(shops))
              if (other.entryId == line.entryId) other.id,
          ]
        : [line.id];
    setState(() {
      for (final id in ids) {
        if (checked) {
          _selected.add(id);
        } else {
          _selected.remove(id);
        }
      }
    });
  }

  void _openProduct(CartLine line) {
    final channel = line.channel;
    final productId = line.productId;
    if (channel != null && productId != null) {
      unawaited(
        ProductRoute(channel: channel, id: productId).push<void>(context),
      );
      return;
    }
    // Manual items link to the seller's page; the website opens it in a new
    // tab.
    final url = Uri.tryParse(line.externalUrl ?? '');
    if (url != null && (url.scheme == 'http' || url.scheme == 'https')) {
      unawaited(ref.read(externalUrlOpenerProvider)(url));
    }
  }

  /// Shows a failed write; a version conflict also reloads the cart (the
  /// website's `reportError`). A 401 is handled by the session going away.
  void _reportFailure(ApiFailure failure, String fallback) {
    if (failure is UnauthorizedFailure) return;
    // The server's own text; the website's generic text when a business
    // error carries none.
    final text = failure is ServerFailure
        ? failure.messageWithFallback(fallback)
        : failure.message;
    ref.read(toasterProvider).error(text);
    if (failure is ServerFailure && failure.statusCode == 409) {
      _pendingQuantities.clear();
      unawaited(ref.read(cartControllerProvider.notifier).reload());
    }
  }

  Future<void> _setQuantity(CartLine line, int wanted) async {
    if (_busy) return;
    final next = CartController.clampQuantity(wanted, stock: line.stock);
    if (next == line.quantity) return;
    setState(() {
      _busy = true;
      _pendingQuantities[line.id] = next;
    });
    try {
      await ref
          .read(cartControllerProvider.notifier)
          .setQuantity(line.id, wanted);
    } on ApiFailure catch (failure) {
      if (mounted) _reportFailure(failure, 'Failed to update quantity'.tr());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pendingQuantities.remove(line.id);
        });
      }
    }
  }

  Future<void> _editQuantity(CartLine line, int quantity) async {
    final value = await showQuantityDialog(
      context,
      initial: quantity,
      max: CartController.clampQuantity(cartMaxQuantity, stock: line.stock),
    );
    if (value != null && mounted) await _setQuantity(line, value);
  }

  Future<void> _confirmDelete(List<CartShop> shops) async {
    final ids = _selectedIds(shops);
    // The footer disables Delete with nothing selected (as the website does).
    if (ids.isEmpty) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Are you sure you want to remove the items selected?'.tr(),
      confirmLabel: 'Delete'.tr(),
    );
    if (!confirmed || !mounted || _busy) return;
    setState(() {
      _busy = true;
      _deleting = true;
    });
    final result = await ref.read(cartControllerProvider.notifier).remove(ids);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _deleting = false;
      _selected.removeAll(result.removedIds);
      if (result.failure == null) _editMode = false;
    });
    final failure = result.failure;
    if (failure != null) _reportFailure(failure, 'Failed to delete item'.tr());
  }

  Future<void> _checkout(
    CartSnapshot snapshot,
    List<String> selectedIds,
  ) async {
    if (_busy || selectedIds.isEmpty) return;
    final selected = selectedIds.toSet();
    final entryIds = {
      for (final line in _available(snapshot.shops))
        if (selected.contains(line.id)) line.entryId,
    };
    final entries = [
      for (final group in snapshot.groups)
        for (final entry in group.entries)
          if (entryIds.contains(entry.id)) entry,
    ];
    final session = ref.read(sessionProvider);
    setState(() => _busy = _previewing = true);
    try {
      final quote = await ref
          .read(checkoutRepositoryProvider)
          .previewCart(entries);
      if (!mounted || ref.read(sessionProvider) != session) return;
      final draft = CheckoutDraft(quote: quote, source: '/cart', grouped: true);
      ref.read(checkoutDraftStoreProvider.notifier).save(draft);
      unawaited(CheckoutRoute(draft: draft.id).push<void>(context));
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        unawaited(const LoginRoute(from: '/cart').push<void>(context));
      } else if (ref.read(sessionProvider) == session) {
        _reportFailure(failure, 'Operation failed'.tr());
      }
    } finally {
      if (mounted) setState(() => _busy = _previewing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartControllerProvider);
    final rate = ref.watch(displayCurrencyProvider);
    final snapshot = cart.value;
    if (snapshot == null) {
      if (cart.hasError) {
        final error = cart.error;
        return _CartFrame(
          header: const _CartHeader(),
          body: Center(
            child: ErrorState(
              failure: error is ApiFailure ? error : null,
              onRetry: () => ref.invalidate(cartControllerProvider),
            ),
          ),
        );
      }
      return const _CartFrame(
        header: _CartHeader(loading: true),
        body: _CartSkeleton(),
      );
    }

    final shops = snapshot.shops;
    final available = _available(shops);
    final selectedIds = _selectedIds(shops);
    final empty = shops.isEmpty;
    final allSelected =
        available.isNotEmpty && selectedIds.length == available.length;

    // Selected goods total: 0 with nothing selected, unknown ("—") when a
    // selected line has no price (the website's `selectedGoodsTotal`).
    int? goods = 0;
    var selectedQuantity = 0;
    for (final line in available) {
      if (!selectedIds.contains(line.id)) continue;
      final quantity = _pendingQuantities[line.id] ?? line.quantity;
      selectedQuantity += quantity;
      final unit = line.unitPriceCents;
      goods = goods == null || unit == null ? null : goods + unit * quantity;
    }
    final subtotal = goods == null ? '—' : formatCnyReferencePrice(goods, rate);

    return Stack(
      children: [
        _CartFrame(
          header: _CartHeader(
            count: empty ? 0 : available.length,
            onEdit: empty ? null : () => setState(() => _editMode = !_editMode),
            editing: _editMode,
          ),
          body: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverRefreshControl(
                onRefresh: () async {
                  setState(_pendingQuantities.clear);
                  await ref.read(cartControllerProvider.notifier).reload();
                },
                refreshTriggerPullDistance: 80,
                refreshIndicatorExtent: refreshHeaderExtent,
                builder: buildRefreshHeader,
              ),
              if (empty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      illustration: EmptyIllustration.cart,
                      style: EmptyStateStyle.cart,
                      caption: 'Your cart is empty!'.tr(),
                      actionLabel: 'START SHOPPING'.tr(),
                      onAction: () => const HomeRoute().go(context),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    16.w,
                    12.w,
                    16.w,
                    16.w,
                  ),
                  sliver: SliverList.separated(
                    itemCount: shops.length + 1,
                    separatorBuilder: (_, _) => SizedBox(height: 12.w),
                    itemBuilder: (context, index) {
                      if (index == shops.length) {
                        return Text(
                          'Domestic shipping and service fee are shown at checkout.'
                              .tr(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.muted,
                          ),
                        );
                      }
                      final shop = shops[index];
                      return CartShopCard(
                        shop: shop,
                        selected: _selected,
                        quantities: _pendingQuantities,
                        busy: _busy,
                        format: (cents) => formatCnyReferencePrice(cents, rate),
                        onToggle: (line) => _toggleLine(shops, line),
                        onOpen: _openProduct,
                        onStep: _setQuantity,
                        onEditQuantity: _editQuantity,
                      );
                    },
                  ),
                ),
            ],
          ),
          footer: empty
              ? null
              : CartFooter(
                  allSelected: allSelected,
                  onToggleAll: () => _toggleAll(shops, checked: !allSelected),
                  subtotal: subtotal,
                  editMode: _editMode,
                  selectedQuantity: selectedQuantity,
                  selectedCount: selectedIds.length,
                  busy: _busy,
                  previewing: _previewing,
                  onCheckout: () => unawaited(_checkout(snapshot, selectedIds)),
                  onDelete: () => unawaited(_confirmDelete(shops)),
                ),
        ),
        if (_deleting)
          const Positioned.fill(
            child: ModalBarrier(dismissible: false, color: Color(0x33000000)),
          ),
        if (_deleting) const Center(child: AppSpinner(size: 28)),
      ],
    );
  }
}
