import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart' show RefreshIndicatorMode;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../widgets/app_spinner.dart';

const _arrow =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#6B7078" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M12 5v14M6 13l6 6 6-6"/></svg>';

/// Height of the header once it has snapped open while refreshing.
const double refreshHeaderExtent = 52;

/// `CupertinoSliverRefreshControl.builder` for the canvas refresh header:
/// "Pull down to refresh" -> "Release to refresh" (arrow flips) ->
/// spinner + "Refreshing…".
Widget buildRefreshHeader(
  BuildContext context,
  RefreshIndicatorMode mode,
  double pulledExtent,
  double refreshTriggerPullDistance,
  double refreshIndicatorExtent,
) {
  if (mode == RefreshIndicatorMode.inactive || pulledExtent <= 0) {
    return const SizedBox.shrink();
  }
  return RefreshHeader(mode: mode);
}

/// The header content for a given [mode] (public for goldens).
class RefreshHeader extends StatelessWidget {
  const RefreshHeader({super.key, required this.mode});

  final RefreshIndicatorMode mode;

  @override
  Widget build(BuildContext context) {
    final refreshing =
        mode == RefreshIndicatorMode.refresh ||
        mode == RefreshIndicatorMode.done;
    final armed = mode == RefreshIndicatorMode.armed;
    final text = refreshing
        ? 'Refreshing…'.tr()
        : armed
        ? 'Release to refresh'.tr()
        : 'Pull down to refresh'.tr();
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: refreshHeaderExtent,
        maxHeight: refreshHeaderExtent,
        child: Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (refreshing)
                const AppSpinner()
              else
                AnimatedRotation(
                  turns: armed ? 0.5 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  child: SvgPicture.string(_arrow, width: 16.w, height: 16.w),
                ),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
