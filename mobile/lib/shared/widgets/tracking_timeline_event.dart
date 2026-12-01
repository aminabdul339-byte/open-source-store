import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

/// The marker and content layout shared by parcel and shipment details.
class TrackingTimelineEvent extends StatelessWidget {
  const TrackingTimelineEvent({
    super.key,
    required this.latest,
    required this.child,
  });

  static const _nodeSize = 12.0;
  static const _nodeTop = 8.0;
  static const nodeCenter = _nodeTop + _nodeSize / 2;
  static const connectorStart = _nodeSize / 2 - 1;

  final bool latest;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12.w,
    children: [
      Container(
        width: _nodeSize,
        height: _nodeSize,
        margin: const EdgeInsets.only(top: _nodeTop),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: latest ? AppColors.primary : AppColors.background,
          border: Border.all(
            color: latest ? AppColors.primary : const Color(0xFFD1D5DB),
            width: 2,
          ),
        ),
      ),
      Expanded(
        child: Padding(padding: const EdgeInsets.only(top: 2), child: child),
      ),
    ],
  );
}
