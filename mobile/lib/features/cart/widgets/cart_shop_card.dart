import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../../../shared/widgets/platform_logo.dart';
import '../data/cart_models.dart';
import 'cart_icons.dart';

const _chipBackground = Color(0xFFF3F3F5);
const _chipText = Color(0xFF4A4F57);
const _quantityBackground = Color(0xFFF5F6F8);
const _ringColor = Color(0xFFC4C8CE);
const _disabledFill = Color(0xFFE5E7EB);

/// Round selection mark of the canvas (20 in a 32 x 44 touch target).
class CartCheck extends StatelessWidget {
  const CartCheck({
    super.key,
    required this.checked,
    required this.onChanged,
    required this.label,
    this.enabled = true,
    this.width,
  });

  final bool checked;
  final VoidCallback? onChanged;
  final String label;
  final bool enabled;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final on = checked && enabled;
    return Semantics(
      button: true,
      checked: on,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onChanged : null,
      child: InkResponse(
        onTap: enabled ? onChanged : null,
        radius: 22,
        child: SizedBox(
          width: width ?? 32.w,
          height: 44,
          child: Center(
            child: Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: !enabled
                    ? _disabledFill
                    : on
                    ? AppColors.primary
                    : AppColors.background,
                border: on ? null : Border.all(width: 2, color: _ringColor),
              ),
              child: on
                  ? Center(
                      child: SvgPicture.string(
                        cartCheckSvg,
                        width: 12.w,
                        height: 12.w,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// One shop: logo and name, then its lines.
class CartShopCard extends StatelessWidget {
  const CartShopCard({
    super.key,
    required this.shop,
    required this.selected,
    required this.quantities,
    required this.busy,
    required this.format,
    required this.onToggle,
    required this.onOpen,
    required this.onStep,
    required this.onEditQuantity,
  });

  final CartShop shop;
  final Set<String> selected;

  /// Quantities being sent, shown until the server answers.
  final Map<String, int> quantities;
  final bool busy;

  /// Formats a CNY amount in the display currency.
  final String Function(int cnyCents) format;
  final void Function(CartLine line) onToggle;
  final void Function(CartLine line) onOpen;
  final void Function(CartLine line, int quantity) onStep;
  final void Function(CartLine line, int quantity) onEditQuantity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PlatformLogo(platform: shop.platform),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  shop.name ?? 'Unknown Shop'.tr(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          for (final line in shop.lines) ...[
            SizedBox(height: 12.w),
            _CartLineRow(
              line: line,
              checked: selected.contains(line.id),
              quantity: quantities[line.id] ?? line.quantity,
              busy: busy,
              format: format,
              onToggle: () => onToggle(line),
              onOpen: () => onOpen(line),
              onStep: (quantity) => onStep(line, quantity),
              onEditQuantity: (quantity) => onEditQuantity(line, quantity),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartLineRow extends StatelessWidget {
  const _CartLineRow({
    required this.line,
    required this.checked,
    required this.quantity,
    required this.busy,
    required this.format,
    required this.onToggle,
    required this.onOpen,
    required this.onStep,
    required this.onEditQuantity,
  });

  final CartLine line;
  final bool checked;
  final int quantity;
  final bool busy;
  final String Function(int cnyCents) format;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final void Function(int quantity) onStep;
  final void Function(int quantity) onEditQuantity;

  @override
  Widget build(BuildContext context) {
    final canEdit = !line.unavailable && !busy;
    final price = line.unitPriceCents;
    return Row(
      children: [
        CartCheck(
          checked: checked,
          enabled: !line.unavailable,
          onChanged: onToggle,
          label: 'Select item'.tr(),
        ),
        SizedBox(width: 10.w),
        GestureDetector(
          onTap: onOpen,
          behavior: HitTestBehavior.opaque,
          child: AppNetworkImage(
            url: line.imageUrl,
            width: 84.w,
            height: 84.w,
            radius: 12,
            semanticLabel: line.title,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: onOpen,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  line.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.sp,
                    height: 1.35,
                    color: AppColors.ink,
                  ),
                ),
              ),
              SizedBox(height: 4.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2),
                decoration: BoxDecoration(
                  color: _chipBackground,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  line.spec,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.sp, color: _chipText),
                ),
              ),
              SizedBox(height: 4.w),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      price == null ? '—' : format(price),
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _QuantityStepper(
                    lineId: line.id,
                    quantity: quantity,
                    enabled: canEdit,
                    onMinus: quantity <= 1 ? null : () => onStep(quantity - 1),
                    onPlus: () => onStep(quantity + 1),
                    onTapNumber: () => onEditQuantity(quantity),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.lineId,
    required this.quantity,
    required this.enabled,
    required this.onMinus,
    required this.onPlus,
    required this.onTapNumber,
  });

  final String lineId;
  final int quantity;
  final bool enabled;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;
  final VoidCallback onTapNumber;

  @override
  Widget build(BuildContext context) {
    final minus = enabled ? onMinus : null;
    return Container(
      height: 30,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ruleSubtle),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            key: ValueKey('cart-minus-$lineId'),
            label: 'Decrease quantity'.tr(),
            glyph: '−',
            onTap: minus,
          ),
          Semantics(
            button: true,
            enabled: enabled,
            label: '${'Quantity'.tr()} $quantity',
            excludeSemantics: true,
            onTap: enabled ? onTapNumber : null,
            child: GestureDetector(
              key: ValueKey('cart-qty-$lineId'),
              onTap: enabled ? onTapNumber : null,
              behavior: HitTestBehavior.opaque,
              child: Container(
                constraints: BoxConstraints(minWidth: 34.w),
                height: 24,
                padding: EdgeInsets.symmetric(horizontal: 6.w),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _quantityBackground,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$quantity',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
          _StepButton(
            key: ValueKey('cart-plus-$lineId'),
            label: 'Increase quantity'.tr(),
            glyph: '+',
            onTap: enabled ? onPlus : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.label,
    required this.glyph,
    required this.onTap,
  });

  final String label;
  final String glyph;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 30.w,
          height: 30,
          child: Center(
            child: Text(
              glyph,
              style: TextStyle(
                fontSize: 16.sp,
                color: onTap == null
                    ? AppColors.placeholder
                    : AppColors.inkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
