import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../../purchase_orders/widgets/order_actions.dart';
import '../data/shipment_models.dart';
import 'shipment_icons.dart';

/// Parcel number with its copy button (canvas `p.num` + copy).
class ParcelNumber extends ConsumerWidget {
  const ParcelNumber({
    super.key,
    required this.number,
    this.fontSize = 13,
    this.weight = FontWeight.w500,
    this.iconSize = 16,
  });

  final String number;
  final double fontSize;
  final FontWeight weight;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empty = number.isEmpty;
    return Row(
      children: [
        Flexible(
          child: Text(
            empty ? '—' : number,
            style: TextStyle(
              fontSize: fontSize.sp,
              fontWeight: weight,
              color: AppColors.ink,
            ),
          ),
        ),
        if (!empty)
          Semantics(
            button: true,
            label: 'Copy parcel number'.tr(),
            excludeSemantics: true,
            onTap: () => copyOrderText(ref, number),
            child: GestureDetector(
              onTap: () => copyOrderText(ref, number),
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: SvgPicture.string(
                    copyGraySvg,
                    width: iconSize,
                    height: iconSize,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The goods lines of a parcel: the first one, the rest behind the blue
/// "Multiple items" chip (canvas `p.shown` / `p.multi`).
class ParcelGoodsList extends StatefulWidget {
  const ParcelGoodsList({
    super.key,
    required this.goods,
    required this.emptyLabel,
    this.imageSize = 96,
    this.gap = 14,
    this.nameSize = 13.5,
    this.showSpec = false,
  });

  final List<ParcelGoods> goods;

  /// Shown beside the placeholder when the parcel has no goods lines.
  final String emptyLabel;
  final double imageSize;
  final double gap;
  final double nameSize;
  final bool showSpec;

  @override
  State<ParcelGoodsList> createState() => _ParcelGoodsListState();
}

class _ParcelGoodsListState extends State<ParcelGoodsList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final goods = widget.goods;
    if (goods.isEmpty) {
      return _GoodsRow(
        size: widget.imageSize,
        nameSize: widget.nameSize,
        name: widget.emptyLabel,
        quantity: null,
      );
    }
    final shown = _expanded ? goods : goods.take(1).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: widget.gap.w,
      children: [
        for (final item in shown)
          _GoodsRow(
            size: widget.imageSize,
            nameSize: widget.nameSize,
            name: item.name,
            imageUrl: item.imageUrl,
            spec: widget.showSpec ? item.spec : '',
            quantity: item.quantity,
          ),
        if (goods.length > 1)
          Semantics(
            button: true,
            expanded: _expanded,
            child: GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x1A1677FF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4.w,
                  children: [
                    Text(
                      _expanded ? 'Collapse'.tr() : 'Multiple items'.tr(),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: const Color(0xFF1677FF),
                      ),
                    ),
                    RotatedBox(
                      quarterTurns: _expanded ? 2 : 0,
                      child: SvgPicture.string(
                        chevronDownSvg('#1677FF', width: '2.6'),
                        width: 12.w,
                        height: 12.w,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GoodsRow extends StatelessWidget {
  const _GoodsRow({
    required this.size,
    required this.nameSize,
    required this.name,
    required this.quantity,
    this.imageUrl,
    this.spec = '',
  });

  final double size;
  final double nameSize;
  final String name;
  final String? imageUrl;
  final String spec;
  final int? quantity;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: (size > 80 ? 14 : 8).w,
    children: [
      Container(
        width: size.w,
        height: size.w,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.divider),
        ),
        child: AppNetworkImage(
          url: imageUrl,
          width: size.w,
          height: size.w,
          radius: 5,
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: (size > 80 ? 8 : 4).w,
          children: [
            Text(
              name.isEmpty ? 'Unnamed product'.tr() : name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: nameSize.sp,
                height: 1.4,
                fontWeight: FontWeight.w400,
                color: AppColors.captionStrong,
              ),
            ),
            if (spec.isNotEmpty)
              Text(
                spec,
                style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
              ),
            if (quantity != null)
              Text(
                'x$quantity',
                style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
              ),
          ],
        ),
      ),
    ],
  );
}

/// "Weight:" / "Dimension:" in two columns (canvas 1fr / 1.5fr).
class ParcelFactsRow extends StatelessWidget {
  const ParcelFactsRow({
    super.key,
    required this.weight,
    required this.dimension,
    this.valueSize = 11.5,
    this.columnGap = 12,
  });

  final String weight;
  final String dimension;
  final double valueSize;
  final double columnGap;

  @override
  Widget build(BuildContext context) {
    Widget fact(String label, String value) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
          ),
          TextSpan(
            text: value,
            style: TextStyle(fontSize: valueSize.sp, color: AppColors.text),
          ),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: columnGap.w,
      children: [
        Expanded(flex: 10, child: fact('Weight:'.tr(), weight)),
        Expanded(flex: 15, child: fact('Dimension:'.tr(), dimension)),
      ],
    );
  }
}

/// Cargo attribute chips; [filled] is the shipment-detail variant (orange).
class ParcelAttributes extends StatelessWidget {
  const ParcelAttributes({
    super.key,
    required this.attributes,
    this.filled = false,
    this.compact = false,
  });

  final List<String> attributes;
  final bool filled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (attributes.isEmpty) {
      return Text(
        '—',
        style: TextStyle(
          fontSize: (filled ? 13 : 11.5).sp,
          color: filled ? const Color(0xFF9CA3AF) : AppColors.muted,
        ),
      );
    }
    return Wrap(
      spacing: (compact ? 6 : 8).w,
      runSpacing: (compact ? 6 : 8).w,
      children: [
        for (final attribute in attributes)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: (compact ? 7 : 8).w,
              vertical: compact ? 2.w : 4,
            ),
            decoration: BoxDecoration(
              color: filled ? AppColors.orange : const Color(0x14CF0C02),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              attribute,
              style: TextStyle(
                fontSize: (compact ? 11 : 11.5).sp,
                color: filled ? AppColors.onPrimary : AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }
}
