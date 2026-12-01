import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';

String _icon(String body, String stroke) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="$stroke" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round">$body</svg>';

// Canvas step icons: clipboard, warehouse, box, card, truck.
const _iconBodies = <String>[
  '<path d="M9 3h6a1 1 0 0 1 1 1v1H8V4a1 1 0 0 1 1-1z"/>'
      '<path d="M8 5H6a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V6a1 1 0 0 0-1-1h-2"/>'
      '<path d="M9 12h6M9 16h4"/>',
  '<path d="M3 10 12 4l9 6v10H3z"/><path d="M8 20v-6h8v6"/>',
  '<path d="M21 8 12 3 3 8v8l9 5 9-5z"/><path d="m3 8 9 5 9-5M12 13v8"/>',
  '<rect x="3" y="6" width="18" height="13" rx="2"/><path d="M3 10h18M7 15h3"/>',
  '<path d="M2 6.5h11v10H2zM13 10h4.5l3.5 3.5v3H13z"/>'
      '<circle cx="7" cy="17.5" r="1.8"/><circle cx="17" cy="17.5" r="1.8"/>',
];

/// The "How it works" card: the site's five process steps.
class FillBuySteps extends StatelessWidget {
  const FillBuySteps({super.key});

  @override
  Widget build(BuildContext context) {
    // l10n-keys: "Submit Order", "Storage & Inspection", "Submit Parcel", "Pay International Shipping", "Wait for Delivery"
    final labels = [
      'Submit Order'.tr(),
      'Storage & Inspection'.tr(),
      'Submit Parcel'.tr(),
      'Pay International Shipping'.tr(),
      'Wait for Delivery'.tr(),
    ];
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(10.w, 14.w, 10.w, 16.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(6.w, 0, 6.w, 14.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'How it works'.tr(),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Stack(
            children: [
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) => CustomPaint(
                    painter: _DashedLine(
                      left: constraints.maxWidth * 0.1,
                      right: constraints.maxWidth * 0.9,
                      y: 19.w,
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  for (final (index, label) in labels.indexed)
                    Expanded(
                      child: _Step(index: index, label: label),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.index, required this.label});

  final int index;
  final String label;

  @override
  Widget build(BuildContext context) {
    final active = index == 0;
    return Column(
      spacing: 8.w,
      children: [
        Container(
          width: 38.w,
          height: 38.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.primary : const Color(0xFFFFF1F0),
            border: Border.all(color: AppColors.background, width: 3),
          ),
          child: SvgPicture.string(
            _icon(_iconBodies[index], active ? '#FFFFFF' : '#CF0C02'),
            width: 18.w,
            height: 18.w,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5.sp,
            height: 1.3,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _DashedLine extends CustomPainter {
  const _DashedLine({required this.left, required this.right, required this.y});

  final double left;
  final double right;
  final double y;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF3C9C5)
      ..strokeWidth = 1.5;
    for (var x = left; x < right; x += 6) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 3).clamp(left, right), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) =>
      old.left != left || old.right != right || old.y != y;
}
