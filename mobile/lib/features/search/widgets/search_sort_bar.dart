import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/search_query.dart';
import 'search_icons.dart';

/// Image search only: Comprehensive, Price (two arrows) and Filter with its
/// active-filter badge.
class SearchSortBar extends StatelessWidget {
  const SearchSortBar({
    super.key,
    required this.refinements,
    required this.onSort,
    required this.onFilter,
  });

  final SearchRefinements refinements;
  final ValueChanged<SearchSort> onSort;
  final VoidCallback onFilter;

  static const _red = '#CF0C02';
  static const _grey = '#B8B8B8';
  static const _text = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final sort = refinements.sort;
    final priceOn = sort != SearchSort.bestMatch;
    final count = refinements.filterCount;
    return SizedBox(
      height: 46,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Button(
              onTap: () => onSort(SearchSort.bestMatch),
              children: [
                _Label(
                  'Comprehensive'.tr(),
                  weight: priceOn ? FontWeight.w400 : FontWeight.w600,
                  color: priceOn ? _text : AppColors.inkSoft,
                ),
              ],
            ),
            _Button(
              onTap: () => onSort(sort.nextPriceSort),
              children: [
                _Label(
                  'Price'.tr(),
                  weight: priceOn ? FontWeight.w600 : FontWeight.w400,
                  color: priceOn ? AppColors.inkSoft : _text,
                ),
                SizedBox(width: 4.w),
                SvgPicture.string(
                  searchPriceArrows(
                    up: sort == SearchSort.priceDesc ? _red : _grey,
                    down: sort == SearchSort.priceAsc ? _red : _grey,
                  ),
                  width: 10.w,
                  height: 14.w,
                ),
              ],
            ),
            _Button(
              onTap: onFilter,
              children: [
                _Label(
                  'Filter'.tr(),
                  weight: FontWeight.w400,
                  color: count > 0 ? AppColors.primary : _text,
                ),
                SizedBox(width: 4.w),
                SvgPicture.string(
                  searchFilterIcon(count > 0 ? _red : '#666666'),
                  width: 16.w,
                  height: 16.w,
                ),
                if (count > 0) ...[
                  SizedBox(width: 4.w),
                  Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {required this.weight, required this.color});

  final String text;
  final FontWeight weight;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 14.sp, fontWeight: weight, color: color),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.onTap, required this.children});

  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    );
  }
}
