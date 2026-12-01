import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/api.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../../../shared/widgets/error_state.dart';
import '../data/forwarding_models.dart';
import '../data/forwarding_repository.dart';
import 'forwarding_controls.dart';
import 'forwarding_icons.dart';

const _title = Color(0xFF1A1A1A);
const _line = Color(0xFFE5E7EB);

/// The tracking bottom sheet of an In Transit shipment (the website's mobile
/// `Sheet`): the international tracking number with a copy button and the
/// carrier events, newest first.
class ForwardingTrackingSheet extends ConsumerWidget {
  const ForwardingTrackingSheet({
    super.key,
    required this.shipmentId,
    required this.trackingNumber,
  });

  final String shipmentId;

  /// The number the list row carries; the tracking answer's own wins.
  final String trackingNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracking = ref.watch(shipmentTrackingProvider(shipmentId));
    final data = tracking.value;
    final number = (data?.trackingNumber?.isNotEmpty ?? false)
        ? data!.trackingNumber!
        : trackingNumber;
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(20.w, 0, 20.w, 12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(width: 36.w),
              Expanded(
                child: Text(
                  'Tracking'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: _title,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Close'.tr(),
                excludeSemantics: true,
                child: InkResponse(
                  onTap: () => Navigator.of(context).maybePop(),
                  radius: 20,
                  child: SizedBox.square(
                    dimension: 36.w,
                    child: Center(
                      child: SvgPicture.string(
                        forwardingCloseSvg,
                        width: 18.w,
                        height: 18.w,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.w),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.w,
            children: [
              Text(
                'International tracking no:'.tr(),
                style: TextStyle(fontSize: 13.sp, color: _bodyInk),
              ),
              LtrText(
                number.isEmpty ? '—' : number,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              if (number.isNotEmpty)
                CopyIconButton(
                  label: 'Copy tracking number'.tr(),
                  color: '#6B7078',
                  side: 28,
                  onTap: () => copyForwardingText(
                    ref,
                    number,
                    success: 'Copied to clipboard'.tr(),
                    failure: 'Copy failed'.tr(),
                  ),
                ),
            ],
          ),
          SizedBox(height: 14.w),
          if (tracking.isLoading && data == null)
            Row(
              spacing: 8.w,
              children: [
                const AppSpinner(size: 14),
                Text(
                  'Loading…'.tr(),
                  style: TextStyle(fontSize: 13.sp, color: AppColors.subtle),
                ),
              ],
            )
          else if (tracking.hasError)
            ErrorState(
              compact: true,
              failure: _failure(tracking.error),
              onRetry: () => ref.invalidate(shipmentTrackingProvider),
            )
          else if (data == null || data.events.isEmpty)
            Text(
              'No logistics information available at the moment'.tr(),
              style: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
            )
          else
            _Timeline(events: data.events.reversed.toList()),
        ],
      ),
    );
  }

  static ApiFailure? _failure(Object? error) =>
      error == null ? null : mapApiError(error);
}

const _bodyInk = AppColors.textSecondary;

class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});

  final List<CarrierTrackingEventsItem> events;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (events.length > 1)
        PositionedDirectional(
          start: 9.w,
          top: 12,
          bottom: 12,
          child: const SizedBox(width: 2, child: ColoredBox(color: _line)),
        ),
      Padding(
        padding: EdgeInsetsDirectional.only(start: 4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < events.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == events.length - 1 ? 0 : 22,
                ),
                child: _EventRow(event: events[i], latest: i == 0),
              ),
          ],
        ),
      ),
    ],
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.latest});

  final CarrierTrackingEventsItem event;
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final text = [
      event.title,
      event.location,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12.w,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: latest ? AppColors.primary : AppColors.background,
              border: Border.all(
                width: 2,
                color: latest ? AppColors.primary : const Color(0xFFD1D5DB),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: latest ? FontWeight.w500 : FontWeight.w400,
                    color: latest ? AppColors.primary : AppColors.muted,
                  ),
                ),
                LtrText(
                  formatEventTime(event.at),
                  style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
