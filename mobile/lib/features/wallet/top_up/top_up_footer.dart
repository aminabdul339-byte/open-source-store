import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';

class TopUpFooter extends StatelessWidget {
  const TopUpFooter({super.key, required this.child, this.forMethod = false});

  final Widget child;
  final bool forMethod;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: forMethod
          ? const BorderRadius.vertical(top: Radius.circular(16))
          : null,
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          offset: Offset(0, -4),
          blurRadius: 16,
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 28),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, forMethod ? 14.w : 12.w, 16.w, 0),
        child: child,
      ),
    ),
  );
}
