import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/shipment_format.dart';
import '../data/shipment_models.dart';
import 'shipment_icons.dart';
import 'shipment_radio_mark.dart';

const _routeDivider = Divider(
  height: 1,
  thickness: 1,
  color: AppColors.borderHairline,
);

/// Inline delivery choices for the currently selected address.
class ShippingTypeSection extends StatelessWidget {
  const ShippingTypeSection({
    super.key,
    required this.loading,
    required this.routes,
    required this.selected,
    required this.reason,
    required this.failure,
    required this.onSelect,
    required this.onRetry,
  });

  final bool loading;
  final List<ChosenRoute> routes;
  final ChosenRoute? selected;
  final String? reason;
  final ApiFailure? failure;
  final ValueChanged<ChosenRoute> onSelect;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final empty = !loading && routes.isEmpty;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16.w, 16.w, 16.w, empty ? 16.w : 6.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14.w),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 8.w,
            children: [
              Expanded(
                child: Text(
                  'Shipping Type'.tr(),
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (!empty)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 146.w),
                  child: Text(
                    'Estimated fee'.tr(),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: AppColors.subtle,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: empty ? 12.w : 4.w),
          if (loading)
            const _RouteSkeleton()
          else if (empty)
            _UnavailableRoutes(
              reason: reason,
              failure: failure,
              onRetry: onRetry,
            )
          else ...[
            for (final (index, route) in routes.indexed) ...[
              if (index > 0) _routeDivider,
              RouteChoiceRow(
                route: route.route,
                selected: route == selected,
                onTap: () => onSelect(route),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// A selectable delivery route in the inline list.
class RouteChoiceRow extends StatelessWidget {
  const RouteChoiceRow({
    super.key,
    required this.route,
    required this.selected,
    required this.onTap,
  });

  final QuoteRoute route;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final days = formatRouteDays(route);
    final color = selected ? AppColors.primary : AppColors.text;
    final name = route.name.isEmpty ? route.code : route.name;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: AppColors.background,
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12.w),
              child: Row(
                spacing: 12.w,
                children: [
                  ShipmentRadioMark(selected: selected),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3.w,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: AppColors.text,
                          ),
                        ),
                        if (days != null)
                          Row(
                            spacing: 4.w,
                            children: [
                              SvgPicture.string(
                                routeClockSvg,
                                width: 13.w,
                                height: 13.w,
                              ),
                              Flexible(
                                child: Text(
                                  '{days} days'.tr(
                                    namedArgs: {
                                      'days': rtl ? '\u2066$days\u2069' : days,
                                    },
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 160.w),
                    child: Text(
                      formatRoutePrice(route),
                      textDirection: TextDirection.ltr,
                      textAlign: rtl ? TextAlign.left : TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteSkeleton extends StatelessWidget {
  const _RouteSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading'.tr(),
    liveRegion: true,
    child: Column(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) _routeDivider,
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.w),
            child: Row(
              spacing: 12.w,
              children: [
                SkeletonBox(width: 20, height: 20.w, radius: 10.w),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      SkeletonBox(width: 120, height: 14),
                      SkeletonBox(width: 70, height: 12),
                    ],
                  ),
                ),
                const SkeletonBox(width: 64, height: 14),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _UnavailableRoutes extends StatelessWidget {
  const _UnavailableRoutes({
    required this.reason,
    required this.failure,
    required this.onRetry,
  });

  static const _background = Color(0xFFF7F8FA);

  final String? reason;
  final ApiFailure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.w),
    decoration: BoxDecoration(
      color: _background,
      borderRadius: BorderRadius.circular(12.w),
    ),
    child: Column(
      children: [
        SizedBox.square(
          dimension: 48.w,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SvgPicture.string(
                      unavailableTruckSvg,
                      width: 26.w,
                      height: 26.w,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                end: -1.w,
                bottom: -1.w,
                child: Container(
                  width: 18.w,
                  height: 18.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B),
                    shape: BoxShape.circle,
                    border: Border.all(color: _background, width: 2),
                  ),
                  child: SvgPicture.string(
                    routeAlertSvg,
                    width: 9.w,
                    height: 9.w,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10.w),
        Text(
          failure?.message ?? 'No suitable route found'.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        SizedBox(height: 4.w),
        if (failure == null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 270.w),
            child: Text(
              reason ??
                  'None of our routes ship these parcels to this address. Try another address, or contact support.'
                      .tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
          )
        else
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              visualDensity: VisualDensity.standard,
              textStyle: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text('Try again'.tr()),
          ),
      ],
    ),
  );
}
