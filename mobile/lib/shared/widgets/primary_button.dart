import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'app_button_size.dart';

/// Red filled button with a disabled colour when the callback is null or
/// [loading] is true. While loading it shows a spinner and ignores taps.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.size = AppButtonSize.pill,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppButtonSize size;

  /// Fill the available width (default). When false the button hugs its label.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(size.radius);
    // While loading the label stays laid out but invisible, so a button that
    // hugs its label keeps its width instead of shrinking to the spinner.
    final content = Stack(
      alignment: Alignment.center,
      children: [
        Visibility(
          visible: !loading,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: size.fontSize.sp,
              fontWeight: size.weight,
              letterSpacing: size == AppButtonSize.cart ? 0.3 : null,
              color: AppColors.onPrimary,
            ),
          ),
        ),
        if (loading)
          SizedBox(
            width: 18.w,
            height: 18.w,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.onPrimary,
            ),
          ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: size.height),
        child: Material(
          color: enabled ? AppColors.primary : AppColors.primaryDisabled,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Container(
              height: size.height,
              width: expand ? double.infinity : null,
              padding: EdgeInsets.symmetric(horizontal: size.horizontalPadding),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
