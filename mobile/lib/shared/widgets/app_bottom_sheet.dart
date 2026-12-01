import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Canvas bottom sheet: 20px top corners, grab handle, capped at 85% of the
/// screen height, safe-area aware and keyboard aware. Resolves to the value
/// passed to `Navigator.pop`, or null when dismissed.
///
/// A sheet whose canvas has no handle and other corners (the search Filter
/// sheet) sets [showHandle], [topRadius] and [maxHeight] (canvas pixels, still
/// capped at 85% of the screen).
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool showHandle = true,
  double topRadius = 20,
  double? maxHeight,
}) {
  final screenCap = MediaQuery.sizeOf(context).height * 0.85;
  final capped = maxHeight == null || maxHeight > screenCap
      ? screenCap
      : maxHeight;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    barrierColor: AppColors.scrimSheet,
    backgroundColor: AppColors.background,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(topRadius)),
    ),
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(maxHeight: capped),
    builder: (context) => _SheetFrame(builder: builder, showHandle: showHandle),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.builder, required this.showHandle});

  final WidgetBuilder builder;
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showHandle) ...[
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.sheetHandle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Flexible(child: builder(context)),
          ],
        ),
      ),
    );
  }
}
