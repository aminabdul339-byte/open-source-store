import 'package:flutter/material.dart';

import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';
import 'history_layout.dart';

const _rowsPerDay = 2;

class HistorySkeleton extends StatelessWidget {
  const HistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final defaults = DefaultTextStyle.of(context);
    final dateLine = TextPainter(
      text: TextSpan(
        text: '0000-00-00',
        style: defaults.style.merge(historyDateStyle),
      ),
      textDirection: TextDirection.ltr,
      locale: Localizations.maybeLocaleOf(context),
      textScaler: MediaQuery.textScalerOf(context),
      textHeightBehavior:
          defaults.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
    )..layout();
    final dateHeight = dateLine.height;
    dateLine.dispose();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var day = 0; day < 2; day++) ...[
          Padding(
            padding: historyDatePadding,
            child: SkeletonBox(width: 90, height: dateHeight),
          ),
          for (var row = 0; row < _rowsPerDay; row++) ...[
            Row(
              spacing: historyThumbnailGap.w,
              children: [
                for (var column = 0; column < historyColumns; column++)
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: SkeletonBox(
                        height: double.infinity,
                        radius: historyThumbnailRadius.w,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(
              height:
                  (row == _rowsPerDay - 1 ? historyDayGap : historyThumbnailGap)
                      .w,
            ),
          ],
        ],
      ],
    );
  }
}
