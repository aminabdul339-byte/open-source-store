import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_button.dart';

/// Product deletion confirms and closes immediately. For an unsubscribe,
/// keep the dialog open with disabled actions until the request succeeds.
class FavoriteRemovalDialog extends StatefulWidget {
  const FavoriteRemovalDialog({
    super.key,
    required this.message,
    required this.confirmLabel,
    this.unsubscribe,
  });

  final String message;
  final String confirmLabel;
  final Future<bool> Function()? unsubscribe;

  @override
  State<FavoriteRemovalDialog> createState() => _FavoriteRemovalDialogState();
}

class _FavoriteRemovalDialogState extends State<FavoriteRemovalDialog> {
  bool _pending = false;

  Future<void> _confirm() async {
    if (_pending) return;
    final unsubscribe = widget.unsubscribe;
    if (unsubscribe == null) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() => _pending = true);
    final removed = await unsubscribe();
    if (!mounted) return;
    if (removed) {
      Navigator.of(context).pop();
    } else {
      setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_pending,
    child: Dialog(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(20.w, 22.w, 20.w, 16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm deletion'.tr(),
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 17.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6.w),
            Text(
              widget.message,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 14.sp,
                height: 1.5,
              ),
            ),
            SizedBox(height: 18.w),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel'.tr(),
                    onPressed: _pending
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: PrimaryButton(
                    label: widget.confirmLabel,
                    onPressed: _confirm,
                    loading: _pending,
                    size: AppButtonSize.dialog,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
