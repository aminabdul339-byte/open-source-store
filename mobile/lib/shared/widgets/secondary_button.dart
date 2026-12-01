import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'app_button_size.dart';

/// White outlined button (dialog "Cancel", inline "Try again").
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.dialog,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonSize size;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final small = size == AppButtonSize.small;
    final radius = BorderRadius.circular(size.radius);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: size.height),
        child: Material(
          color: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: small ? AppColors.divider : AppColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: size.height,
              width: expand ? double.infinity : null,
              padding: EdgeInsets.symmetric(horizontal: size.horizontalPadding),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: size.weight,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
