import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/me_entries.dart';
import 'me_icons.dart';

/// One tile of a section card: icon, label and an optional count badge.
class MeTile {
  const MeTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  /// Hidden when null or 0.
  final int? count;
}

/// White rounded card with a title, an optional "View all" link and a grid
/// of [tiles] ([columns] per row).
class MeSectionCard extends StatelessWidget {
  const MeSectionCard({
    super.key,
    required this.title,
    required this.tiles,
    this.columns = 4,
    this.onViewAll,
  });

  final String title;
  final List<MeTile> tiles;
  final int columns;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final rows = <List<MeTile>>[
      for (var i = 0; i < tiles.length; i += columns)
        tiles.sublist(
          i,
          i + columns > tiles.length ? tiles.length : i + columns,
        ),
    ];
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 14.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (onViewAll != null)
                  Semantics(
                    button: true,
                    label: 'View all'.tr(),
                    excludeSemantics: true,
                    onTap: onViewAll,
                    child: GestureDetector(
                      onTap: onViewAll,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View all'.tr(),
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: AppColors.muted,
                              ),
                            ),
                            SizedBox(width: 2.w),
                            // Same chevron as "Wallet balance".
                            SvgPicture.string(
                              walletChevronSvg,
                              width: 12,
                              height: 12,
                              matchTextDirection: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8.w),
          for (var r = 0; r < rows.length; r++) ...[
            if (r > 0) SizedBox(height: 16.w),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < columns; c++)
                  Expanded(
                    child: c < rows[r].length
                        ? _TileView(tile: rows[r][c])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TileView extends StatelessWidget {
  const _TileView({required this.tile});

  final MeTile tile;

  @override
  Widget build(BuildContext context) {
    final count = tile.count ?? 0;
    final badge = formatBadgeCount(count);
    return Semantics(
      button: true,
      label: badge.isEmpty ? tile.label : '${tile.label}, $badge',
      excludeSemantics: true,
      onTap: tile.onTap,
      child: GestureDetector(
        onTap: tile.onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 1.w),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  SvgPicture.string(tile.icon, width: 28.w, height: 28.w),
                  if (badge.isNotEmpty)
                    PositionedDirectional(
                      top: -5,
                      end: -9,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: AppColors.background,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            fontSize: 10,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 6.w),
              Text(
                tile.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.sp,
                  height: 1.25,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
