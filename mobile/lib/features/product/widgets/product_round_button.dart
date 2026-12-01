import 'package:flutter/material.dart';

import '../../../core/theme/scale.dart';
import 'product_icons.dart';

class ProductRoundButton extends StatelessWidget {
  const ProductRoundButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.matchTextDirection = false,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;
  final bool matchTextDirection;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40.w,
          height: 40.w,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x66000000),
            ),
            child: Center(
              child: svgIcon(
                icon,
                size: 20.w,
                color: Colors.white,
                matchTextDirection: matchTextDirection,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
