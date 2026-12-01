import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/router.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/category_image.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../categories/data/product_categories.dart';

/// How many top-level categories the Home grid shows before "All".
const homeCategoryCount = 9;

const _columns = 5;

const _allGlyph =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<rect x="3.5" y="3.5" width="7" height="7" rx="2" fill="#CF0C02"/>'
    '<rect x="13.5" y="3.5" width="7" height="7" rx="2" fill="#FF8A3D"/>'
    '<rect x="3.5" y="13.5" width="7" height="7" rx="2" fill="#FF8A3D"/>'
    '<rect x="13.5" y="13.5" width="7" height="7" rx="2" fill="#CF0C02"/>'
    '</svg>';

/// Category entry grid: the first 9 top-level categories + "All" (Categories
/// tab), five per row, with a skeleton while loading and an error state with
/// retry.
class CategoryGrid extends ConsumerWidget {
  const CategoryGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(productCategoriesProvider);
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: EdgeInsets.fromLTRB(6.w, 14.w, 6.w, 12.w),
        child: categories.when(
          loading: () => const _GridSkeleton(),
          error: (error, _) => ErrorState(
            compact: true,
            failure: error is ApiFailure ? error : null,
            onRetry: () => ref.invalidate(productCategoriesProvider),
          ),
          data: (all) => _Grid(
            items: [
              ...topLevelCategories(all)
                  .take(homeCategoryCount)
                  .map<Widget>(_CategoryTile.new),
              const _AllTile(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.items});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var start = 0; start < items.length; start += _columns) ...[
          if (start > 0) SizedBox(height: 12.w),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + _columns; i++)
                Expanded(child: i < items.length ? items[i] : const SizedBox()),
            ],
          ),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile(this.category);

  final ProductCategory category;

  @override
  Widget build(BuildContext context) {
    return _Tile(
      image: CategoryImage(url: category.imageUrl),
      label: category.name,
      // The website searches products with the category (`/category/<name>`);
      // the keyword is the term the API provides for that search.
      onTap: () => SearchResultsRoute(
        keyword: category.keyword,
        category: category.name,
      ).push<void>(context),
    );
  }
}

class _AllTile extends StatelessWidget {
  const _AllTile();

  @override
  Widget build(BuildContext context) {
    return _Tile(
      image: Container(
        width: 50.w,
        height: 50.w,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFFFF1EF),
          shape: BoxShape.circle,
        ),
        child: SvgPicture.string(_allGlyph, width: 24.w, height: 24.w),
      ),
      label: 'All'.tr(),
      onTap: () => const CategoriesRoute().go(context),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.image, required this.label, required this.onTap});

  final Widget image;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              image,
              SizedBox(height: 5.w),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  height: 1.3,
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

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  static const _labelWidths = [
    34.0,
    40.0,
    30.0,
    38.0,
    26.0,
    36.0,
    32.0,
    40.0,
    28.0,
    22.0,
  ];

  @override
  Widget build(BuildContext context) {
    return _Grid(
      items: [
        for (final width in _labelWidths)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SkeletonBox(width: 50, height: 50.w, radius: 25),
              SizedBox(height: 7.w),
              SkeletonBox(width: width, height: 9, radius: 5),
            ],
          ),
      ],
    );
  }
}
