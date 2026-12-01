import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/purchase_order_status.dart';
import 'purchase_order_icons.dart';

const _stepRing = Color(0xFFE2E4F0);
const _bubble = Color(0x1AFF6A00);
const _circle = 50.0;

/// The 4-step progress (Purchasing, Warehouse, Dispatch, Transport) with its
/// bubble: the message, the parcel numbers and the action of the step.
class OrderProgressCard extends StatelessWidget {
  const OrderProgressCard({
    super.key,
    required this.progress,
    required this.onGoToPacking,
    required this.onTracking,
    required this.onCheckParcel,
  });

  final OrderProgress progress;
  final VoidCallback onGoToPacking;
  final VoidCallback onTracking;
  final VoidCallback onCheckParcel;

  @override
  Widget build(BuildContext context) {
    final labels = [
      'Purchasing'.tr(),
      'Warehouse'.tr(),
      'Dispatch'.tr(),
      'Transport'.tr(),
    ];
    final active = progress.active;
    final white = orderStepSvgs('#FFFFFF');
    final grey = orderStepSvgs('#9CA3AF');
    final action = switch (progress.action) {
      ProgressAction.none => null,
      ProgressAction.goToPacking => ('go to packing'.tr(), onGoToPacking),
      ProgressAction.tracking => ('Tracking'.tr(), onTracking),
      ProgressAction.checkParcel => ('Check Parcel'.tr(), onCheckParcel),
    };
    final message = progress.message;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < 4; i++) ...[
                  _Step(
                    label: labels[i],
                    svg: i <= active ? white[i] : grey[i],
                    active: i <= active,
                  ),
                  if (i < 3)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.fromLTRB(4.w, 25, 4.w, 0),
                        color: i + 1 <= active ? AppColors.orange : _stepRing,
                      ),
                    ),
                ],
              ],
            ),
          ),
          SizedBox(height: 14.w),
          LayoutBuilder(
            builder: (context, constraints) {
              final arrow =
                  _circle / 2 + active * (constraints.maxWidth - _circle) / 3;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: _bubble,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(12.w),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (message != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  message,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    height: 1.5,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            if (progress.parcelLabel != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Wrap(
                                  spacing: 8.w,
                                  runSpacing: 4,
                                  children: [
                                    for (final text in [
                                      progress.parcelLabel!,
                                      ...progress.parcelNumbers,
                                    ])
                                      Text(
                                        text,
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.inkSoft,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            if (action != null)
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: Padding(
                                  padding: EdgeInsets.only(top: 12.w),
                                  child: _BubbleButton(
                                    label: action.$1,
                                    onTap: action.$2,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: -8,
                    start: arrow - 8,
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        size: const Size(16, 8),
                        painter: const _ArrowPainter(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.svg, required this.active});

  final String label;
  final String svg;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _circle,
    child: Column(
      children: [
        Container(
          width: _circle,
          height: _circle,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.orange : AppColors.background,
            border: Border.all(
              width: 4,
              color: active ? AppColors.background : _stepRing,
            ),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x4DF97316),
                      offset: Offset(0, 12),
                      blurRadius: 18,
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: SvgPicture.string(svg, width: 24, height: 24),
        ),
        const SizedBox(height: 4),
        // The label may be wider than its column; it stays centred on it.
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(12.sp) * 1.6,
          child: OverflowBox(
            maxWidth: 90.w,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.orange : AppColors.faint,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _BubbleButton extends StatelessWidget {
  const _BubbleButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.orange,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4.w,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onPrimary,
                ),
              ),
              SvgPicture.string(
                orderArrowSvg,
                width: 16.w,
                height: 16.w,
                matchTextDirection: true,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close(),
      Paint()..color = _bubble,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => false;
}
