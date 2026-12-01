import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/currency/display_price.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_network_image.dart';
import '../cart/cart_badge_provider.dart';
import '../cart/data/cart_controller.dart';
import '../checkout/data/checkout_draft.dart';
import '../checkout/data/checkout_repository.dart';
import 'data/product_detail.dart';
import 'data/product_providers.dart';
import 'data/product_repository.dart';
import 'data/product_request.dart';
import 'data/sku_catalog.dart';
import 'widgets/image_preview.dart';
import 'widgets/product_icons.dart';

/// Which bottom-bar button opened the sheet.
enum SkuAction { addToCart, buyNow }

/// SKU sheet (canvas SkuSheet). [loginFrom] is the product's own location, the
/// `from` of the sign-in gate.
Future<void> showSkuSheet(
  BuildContext context, {
  required ProductRequest request,
  required SkuAction action,
  String? loginFrom,
}) {
  return showAppBottomSheet<void>(
    context,
    showHandle: false,
    topRadius: 16,
    maxHeight: 640,
    builder: (context) =>
        SkuSheet(request: request, action: action, loginFrom: loginFrom),
  );
}

const _line = Color(0xFFF3F4F6);
const _chipBorder = Color(0xFFD6DCE3);
const _red = Color(0xFFEF4444);

class SkuSheet extends ConsumerStatefulWidget {
  const SkuSheet({
    super.key,
    required this.request,
    required this.action,
    this.loginFrom,
    @visibleForTesting this.initialAttention = false,
  });

  /// Starts with the unticked-agreement nudge showing (goldens).
  final bool initialAttention;

  final ProductRequest request;
  final SkuAction action;
  final String? loginFrom;

  @override
  ConsumerState<SkuSheet> createState() => _SkuSheetState();
}

class _SkuSheetState extends ConsumerState<SkuSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _nudge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late bool _attention = widget.initialAttention;
  bool _submitting = false;

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  void _remind() {
    setState(() => _attention = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(_nudge.forward(from: 0));
    }
  }

  void _toggleAgree({required bool agreed}) {
    unawaited(
      ref.read(purchaseNoticeAgreedProvider.notifier).set(agreed: agreed),
    );
    if (agreed) setState(() => _attention = false);
  }

  void _goToLogin() {
    final from = widget.loginFrom;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(
      Uri(
        path: '/login',
        queryParameters: from == null ? null : {'from': from},
      ).toString(),
    );
  }

  Future<void> _submit(ProductDetail product, SkuSelection selection) async {
    if (_submitting) return;
    if (!ref.read(purchaseNoticeAgreedProvider)) {
      _remind();
      return;
    }
    final sku = selection.sku;
    if (!selection.canAdd || sku == null) return;
    final session = ref.read(sessionProvider);
    if (session is! SignedIn) {
      _goToLogin();
      return;
    }
    final toaster = ref.read(toasterProvider);
    final repository = ref.read(productRepositoryProvider);
    final container = ProviderScope.containerOf(context);
    setState(() => _submitting = true);
    try {
      if (widget.action == SkuAction.buyNow) {
        final quote = await ref
            .read(checkoutRepositoryProvider)
            .previewProduct(product, sku.skuId, selection.quantity);
        if (!mounted || ref.read(sessionProvider) != session) return;
        final route = ProductRoute(channel: product.channel, id: product.id);
        final draft = CheckoutDraft(
          quote: quote,
          source: widget.loginFrom ?? route.location,
          grouped: false,
        );
        ref.read(checkoutDraftStoreProvider.notifier).save(draft);
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        unawaited(router.push<void>(CheckoutRoute(draft: draft.id).location));
        return;
      }
      await repository.addToCart(
        channel: product.channel,
        productId: product.id,
        skuId: sku.skuId,
        quantity: selection.quantity,
      );
      container
        ..invalidate(cartItemCountProvider)
        // The Cart tab stays alive in the shell; show the new line there too.
        ..invalidate(cartControllerProvider);
      toaster.success('Added to cart'.tr());
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      final failure = mapApiError(error);
      if (failure is UnauthorizedFailure) {
        if (mounted) _goToLogin();
      } else {
        final message = failure.message;
        toaster.error(message.isEmpty ? 'Operation failed'.tr() : message);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    // The sheet opens from a loaded page; this only covers a first frame.
    final product = ref.watch(productDetailProvider(request)).value;
    if (product == null) return const SizedBox.shrink();
    final selection = ref.watch(skuSelectionStateProvider(request));
    final notifier = ref.read(skuSelectionStateProvider(request).notifier);
    final rate = ref.watch(displayCurrencyProvider);
    final agreed = ref.watch(purchaseNoticeAgreedProvider);

    final line = quoteLineFor(product, selection);
    final quote = line == null ? null : ref.watch(productQuoteProvider(line));
    final quoteLoading = line != null && (quote?.isLoading ?? false);
    final quoted = selection.canAdd ? quote?.value : null;
    final freight = quote?.value;

    final unit = spuUnitPriceCnyCents(
      selection.quantity,
      product.priceTiers,
      product.displayPriceCnyCents,
    );
    final headerImage =
        selection.image ??
        (product.images.isEmpty ? null : product.images.first);
    final total = quoted == null
        ? null
        : quoted.goodsCnyCents + (freight?.shippingCnyCents ?? 0);

    String money(int? cents) =>
        cents == null ? '-' : formatCnyReferencePrice(cents, rate);

    return PopScope(
      canPop: !_submitting,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            image: headerImage,
            price: unit == null ? '-' : money(unit),
            onPreview: headerImage == null
                ? null
                : () => unawaited(
                    showImagePreview(
                      context,
                      images: [headerImage],
                      initialIndex: 0,
                      hero: false,
                    ),
                  ),
            onClose: () => Navigator.of(context).maybePop(),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(16.w, 16.w, 16.w, 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final group in selection.catalog.groups) ...[
                    _GroupTitle(group.name),
                    SizedBox(height: 10.w),
                    Wrap(
                      spacing: (group.hasImages ? 12 : 10).w,
                      runSpacing: (group.hasImages ? 12 : 10).w,
                      children: [
                        for (final option in group.options)
                          _OptionChip(
                            option: option,
                            imageChip: group.hasImages,
                            selected: selection.options[group.id] == option.id,
                            disabled: selection.catalog.isDisabled(
                              selection.options,
                              group,
                              option,
                            ),
                            onTap: () => notifier.select(group, option),
                          ),
                      ],
                    ),
                    SizedBox(height: 20.w),
                  ],
                  Text(
                    'Quantity'.tr(),
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.faint,
                    ),
                  ),
                  SizedBox(height: 10.w),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16.w,
                    runSpacing: 8.w,
                    children: [
                      _Stepper(
                        quantity: selection.quantity,
                        canDecrement: selection.canDecrement,
                        canIncrement: selection.canIncrement,
                        onDecrement: notifier.decrement,
                        onIncrement: notifier.increment,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${'Inventory'.tr()}(${selection.sku == null ? 0 : (selection.stock ?? '—')})',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.subtle,
                            ),
                          ),
                          SizedBox(height: 2.w),
                          Text(
                            '${'Minimum order quantity'.tr()} : ${selection.minQty}',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _line)),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 10.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Totals(
                    quantity: selection.canAdd ? selection.quantity : 0,
                    total: total == null ? null : money(total),
                    amount: quoted == null ? '-' : money(quoted.goodsCnyCents),
                    freight: freight == null
                        ? '-'
                        : money(freight.shippingCnyCents),
                    freightLoading: quoteLoading,
                  ),
                  SizedBox(height: 12.w),
                  AnimatedBuilder(
                    animation: _nudge,
                    builder: (context, child) {
                      final dx = TweenSequence<double>([
                        TweenSequenceItem(
                          tween: Tween(begin: 0, end: -6),
                          weight: 1,
                        ),
                        TweenSequenceItem(
                          tween: Tween(begin: -6, end: 6),
                          weight: 2,
                        ),
                        TweenSequenceItem(
                          tween: Tween(begin: 6, end: -4),
                          weight: 2,
                        ),
                        TweenSequenceItem(
                          tween: Tween(begin: -4, end: 4),
                          weight: 2,
                        ),
                        TweenSequenceItem(
                          tween: Tween(begin: 4, end: 0),
                          weight: 1,
                        ),
                      ]).transform(_nudge.value);
                      return Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      );
                    },
                    child: _AgreementRow(
                      agreed: agreed,
                      attention: _attention && !agreed,
                      onToggle: () => _toggleAgree(agreed: !agreed),
                      onOpenNotice: () => unawaited(
                        const AgreementRoute(
                          slug: 'purchasing-agent-disclaimer',
                        ).push<void>(context),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.w),
                  _ConfirmButton(
                    label: widget.action == SkuAction.buyNow
                        ? 'Buy Now'.tr()
                        : 'Add To Cart'.tr(),
                    enabled: !agreed || selection.canAdd,
                    loading: _submitting,
                    onTap: () => unawaited(_submit(product, selection)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.image,
    required this.price,
    required this.onPreview,
    required this.onClose,
  });

  final String? image;
  final String price;
  final VoidCallback? onPreview;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.w),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Preview image'.tr(),
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onPreview,
                child: SizedBox(
                  width: 64.w,
                  height: 64.w,
                  child: AppNetworkImage(url: image, radius: 8),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    price,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: _red,
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Close'.tr(),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: SizedBox(
                  width: 36.w,
                  height: 36.w,
                  child: Center(
                    child: svgIcon(
                      closeGraySvg(AppColors.textMuted),
                      size: 20.w,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Text(
    name,
    style: TextStyle(
      fontSize: 16.sp,
      fontWeight: FontWeight.w700,
      color: AppColors.inkSoft,
    ),
  );
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.option,
    required this.imageChip,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final SkuOption option;
  final bool imageChip;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: option.name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: disabled ? null : onTap,
        child: Opacity(
          opacity: disabled ? 0.4 : 1,
          child: imageChip
              ? Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? primary : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: AppNetworkImage(url: option.image, radius: 8.5),
                )
              : Container(
                  constraints: BoxConstraints(minWidth: 64.w, minHeight: 36),
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: selected ? const Color(0xFFFFF5F4) : Colors.white,
                    border: Border.all(color: selected ? primary : _chipBorder),
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      option.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: selected ? primary : AppColors.inkSoft,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.quantity,
    required this.canDecrement,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final bool canDecrement;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  Widget _button({
    required String label,
    required bool enabled,
    required VoidCallback onTap,
    required Widget icon,
  }) => Semantics(
    button: true,
    enabled: enabled,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          width: 40.w,
          height: 40,
          alignment: Alignment.center,
          child: icon,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: _chipBorder);
    return Container(
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _chipBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _button(
              label: 'Decrease quantity'.tr(),
              enabled: canDecrement,
              onTap: onDecrement,
              icon: svgIcon(minusSvg, size: 16.w),
            ),
            Container(
              width: 56.w,
              decoration: const BoxDecoration(
                border: Border.symmetric(vertical: side),
              ),
              alignment: Alignment.center,
              child: Text(
                '$quantity',
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
            ),
            _button(
              label: 'Increase quantity'.tr(),
              enabled: canIncrement,
              onTap: onIncrement,
              icon: svgIcon(plusSvg, size: 16.w),
            ),
          ],
        ),
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({
    required this.quantity,
    required this.total,
    required this.amount,
    required this.freight,
    required this.freightLoading,
  });

  final int quantity;
  final String? total;
  final String amount;
  final String freight;
  final bool freightLoading;

  @override
  Widget build(BuildContext context) {
    final grey = TextStyle(fontSize: 12.sp, color: AppColors.textMuted);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 32.w,
          height: 32.w,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(child: svgIcon(clipboardSvg, size: 32.w)),
              if (quantity > 0)
                PositionedDirectional(
                  top: -4,
                  end: -6.w,
                  child: Container(
                    constraints: BoxConstraints(minWidth: 18.w),
                    height: 18,
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    decoration: BoxDecoration(
                      color: _red,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$quantity',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Directionality(
            textDirection: Directionality.of(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8.w,
                  children: [
                    if (total != null)
                      Text(
                        total!,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                          color: _red,
                        ),
                      ),
                    Text('${'Product amount'.tr()} $amount', style: grey),
                  ],
                ),
                SizedBox(height: 2.w),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${'Domestic freight'.tr()} ', style: grey),
                    if (freightLoading)
                      SizedBox(
                        width: 12.w,
                        height: 12.w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 1.5,
                        ),
                      )
                    else
                      Text(
                        freight,
                        textDirection: TextDirection.ltr,
                        style: grey.copyWith(color: AppColors.captionStrong),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// `I agree 'Purchase Notice'`: the part in quotes is the link.
List<String> splitPurchaseNotice(String text) {
  const openers = '《「«„“‘';
  const closers = {'《': '》', '「': '」', '«': '»', '„': '”', '“': '”', '‘': '’'};
  var open = -1;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    final isAscii = c == "'" || c == '"';
    final startsWord = i == 0 || text[i - 1] == ' ' || text[i - 1] == ' ';
    if (openers.contains(c) || (isAscii && startsWord)) {
      open = i;
      break;
    }
  }
  if (open < 0) return [text];
  final opener = text[open];
  final candidates = opener == "'" || opener == '"'
      ? [opener]
      : [closers[opener]!, '”', '’'];
  var close = -1;
  for (var i = text.length - 1; i > open; i--) {
    if (candidates.contains(text[i])) {
      close = i;
      break;
    }
  }
  if (close < 0) return [text];
  return [
    text.substring(0, open),
    text.substring(open, close + 1),
    text.substring(close + 1),
  ];
}

class _AgreementRow extends StatelessWidget {
  const _AgreementRow({
    required this.agreed,
    required this.attention,
    required this.onToggle,
    required this.onOpenNotice,
  });

  final bool agreed;
  final bool attention;
  final VoidCallback onToggle;
  final VoidCallback onOpenNotice;

  @override
  Widget build(BuildContext context) {
    final color = attention ? AppColors.primary : AppColors.textMuted;
    final style = TextStyle(fontSize: 12.sp, height: 20 / 12, color: color);
    final parts = splitPurchaseNotice("I agree 'Purchase Notice'".tr());
    final link = TextStyle(
      decoration: TextDecoration.underline,
      decorationColor: color,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          checked: agreed,
          button: true,
          label: "I agree 'Purchase Notice'".tr(),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.only(top: 2.w, right: 4.w, bottom: 4.w),
              child: Container(
                width: 16.w,
                height: 16.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: agreed ? AppColors.primary : Colors.white,
                  border: Border.all(
                    color: agreed || attention
                        ? AppColors.primary
                        : Colors.black,
                  ),
                ),
                alignment: Alignment.center,
                child: agreed ? svgIcon(checkSvg, size: 10.w) : null,
              ),
            ),
          ),
        ),
        SizedBox(width: 4.w),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenNotice,
            child: Text.rich(
              TextSpan(
                children: [
                  for (var i = 0; i < parts.length; i++)
                    TextSpan(
                      text: parts[i],
                      style: parts.length == 1 || i == 1 ? link : null,
                    ),
                ],
              ),
              style: style,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.label,
    required this.enabled,
    required this.loading,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final canTap = enabled && !loading;
    return Semantics(
      button: true,
      enabled: canTap,
      label: label,
      excludeSemantics: true,
      onTap: canTap ? onTap : null,
      child: GestureDetector(
        onTap: canTap ? onTap : null,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: canTap ? AppColors.primary : AppColors.primaryDisabled,
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility(
                visible: !loading,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              if (loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
