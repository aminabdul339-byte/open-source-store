import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import 'shipment_icons.dart';

/// Selection indicator for address and delivery options.
class ShipmentRadioMark extends StatelessWidget {
  const ShipmentRadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    width: 20.w,
    height: 20.w,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected ? AppColors.primary : AppColors.background,
      border: selected
          ? null
          : Border.all(color: const Color(0xFFD1D5DB), width: 2),
    ),
    child: selected
        ? SvgPicture.string(checkWhiteSvg, width: 12.w, height: 12.w)
        : null,
  );
}
