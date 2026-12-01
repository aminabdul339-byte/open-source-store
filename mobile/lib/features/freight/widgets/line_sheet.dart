import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/shipping_estimates/models/channel.dart';
import '../../../gen/shipping_estimates/models/channel_services_item.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/freight_repository.dart';
import 'freight_icons.dart';

/// The line details sheet of a quote: [eta] and [price] come from the
/// estimate, the rest from `GET /api/shipping/calculator/channel`.
Future<void> showFreightLineSheet(
  BuildContext context, {
  required String code,
  required String country,
  required String name,
  required String eta,
  required String price,
}) => showAppBottomSheet<void>(
  context,
  showHandle: false,
  builder: (_) => _LineSheet(
    channel: (code: code, country: country),
    name: name,
    eta: eta,
    price: price,
  ),
);

const _heading = Color(0xFF111827);

class _LineSheet extends ConsumerWidget {
  const _LineSheet({
    required this.channel,
    required this.name,
    required this.eta,
    required this.price,
  });

  final ({String code, String country}) channel;
  final String name;
  final String eta;
  final String price;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(freightChannelProvider(channel));
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8, 16.w, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36.w,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9DCE2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          SizedBox(height: 10.w),
          Padding(
            padding: EdgeInsets.fromLTRB(4.w, 4.w, 4.w, 12.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8.w,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: _heading,
                          ),
                        ),
                      ),
                      SizedBox(height: 6.w),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 6.w,
                        children: [
                          if (eta.isNotEmpty)
                            _Chip(
                              text: eta,
                              background: AppColors.pageBackground,
                              color: AppColors.captionStrong,
                            ),
                          _Chip(
                            text: price,
                            background: const Color(0xFFFFF1F0),
                            color: AppColors.primary,
                            bold: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Close'.tr(),
                  excludeSemantics: true,
                  onTap: () => Navigator.of(context).pop(),
                  child: InkResponse(
                    onTap: () => Navigator.of(context).pop(),
                    radius: 22,
                    child: SizedBox(
                      width: 36.w,
                      height: 36,
                      child: Center(
                        child: SvgPicture.string(
                          freightCloseIcon,
                          width: 18.w,
                          height: 18.w,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: detail.when(
              skipLoadingOnRefresh: false,
              loading: () => const _DetailSkeleton(),
              error: (error, _) => SingleChildScrollView(
                child: ErrorState(
                  compact: true,
                  failure: error as ApiFailure,
                  padding: EdgeInsets.symmetric(
                    horizontal: 4.w,
                    vertical: 12.w,
                  ),
                  onRetry: () =>
                      ref.invalidate(freightChannelProvider(channel)),
                ),
              ),
              data: (data) => _Detail(channel: data),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.background,
    required this.color,
    this.bold = false,
  });

  final String text;
  final Color background;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.w),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: color,
        ),
      ),
    ),
  );
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading'.tr(),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 10.w,
        children: const [
          SkeletonBox(height: 14),
          SkeletonBox(height: 14),
          SkeletonBox(height: 120, radius: 12),
          SkeletonBox(height: 14),
          SkeletonBox(height: 60, radius: 12),
        ],
      ),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.channel});

  final Channel channel;

  @override
  Widget build(BuildContext context) {
    final description = channel.description?.trim() ?? '';
    final range = channel.range ?? '';
    final volumetric = channel.volumetric?.trim() ?? '';
    final delivery = [
      for (final item in channel.delivery)
        if (item.trim().isNotEmpty) item,
    ];
    final regions = channel.regions;
    final restrictions = [
      for (final item in channel.restrictions)
        if (item.trim().isNotEmpty) item,
    ];
    final services = [
      for (final service in channel.services)
        if (service.name.trim().isNotEmpty ||
            service.description?.trim().isNotEmpty == true ||
            service.price?.trim().isNotEmpty == true)
          service,
    ];
    final detailTextStyle = TextStyle(
      fontSize: 12.5.sp,
      height: 1.6,
      color: AppColors.textSecondary,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18.w,
        children: [
          if (description.isNotEmpty)
            Text(
              description,
              style: TextStyle(
                fontSize: 13.sp,
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
          if (range.trim().isNotEmpty)
            _Section(
              title: 'Weight Range (KG)'.tr(),
              child: Text(range, style: detailTextStyle),
            ),
          if (delivery.isNotEmpty)
            _Section(
              title: 'Delivery'.tr(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4.w,
                children: [
                  for (final item in delivery)
                    Text(item, style: detailTextStyle),
                ],
              ),
            ),
          if (regions.isNotEmpty)
            _Section(
              title: 'Delivery Area'.tr(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.borderHairline),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      for (var i = 0; i < regions.length; i++)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: i == regions.length - 1
                                ? null
                                : const Border(
                                    bottom: BorderSide(
                                      color: AppColors.borderHairline,
                                    ),
                                  ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 10.w,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 10.w,
                              children: [
                                Expanded(
                                  child: Text(
                                    regions[i].name,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                if ((regions[i].eta ?? '').isNotEmpty)
                                  Text(
                                    regions[i].eta!,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      color: AppColors.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (volumetric.isNotEmpty)
            _Section(
              title: 'Volume weight'.tr(),
              child: Text(volumetric, style: detailTextStyle),
            ),
          if (restrictions.isNotEmpty)
            _Section(
              title: 'Embargo clause'.tr(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6.w,
                children: [
                  for (final item in restrictions)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 18.w,
                          child: Text(
                            '•',
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (services.isNotEmpty)
            _Section(
              title: 'Services'.tr(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8.w,
                children: [
                  for (final service in services) _ServiceTile(service),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile(this.service);

  final ChannelServicesItem service;

  @override
  Widget build(BuildContext context) {
    final name = service.name.trim();
    final mode = service.mode.trim();
    final description = service.description ?? '';
    final price = service.price?.trim() ?? '';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4.w,
          children: [
            if (name.isNotEmpty || mode.isNotEmpty)
              Wrap(
                spacing: 6.w,
                runSpacing: 2.w,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (name.isNotEmpty)
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                  if (mode.isNotEmpty)
                    Text(
                      mode,
                      style: TextStyle(fontSize: 11.sp, color: AppColors.muted),
                    ),
                ],
              ),
            if (description.trim().isNotEmpty)
              Text(
                description,
                style: TextStyle(
                  fontSize: 12.sp,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            if (price.isNotEmpty)
              Wrap(
                spacing: 4.w,
                children: [
                  Text(
                    '${'Price'.tr()}:',
                    style: TextStyle(fontSize: 12.5.sp, color: AppColors.muted),
                  ),
                  Text(
                    price,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 12.5.sp, color: AppColors.ink),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.only(bottom: 8.w),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              color: _heading,
            ),
          ),
        ),
      ),
      child,
    ],
  );
}
