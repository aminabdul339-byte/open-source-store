import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/category_image.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import 'data/category_tree.dart';
import 'data/product_categories.dart';

const _searchGlass =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="2.2" stroke-linecap="round">'
    '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.6-3.6"/></svg>';
const _camera =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#333333" stroke-width="1.8" stroke-linejoin="round">'
    '<path d="M4 8.2a1.6 1.6 0 0 1 1.6-1.6h2.2l1.4-2.2h5.6l1.4 2.2h2.2A1.6 1.6 '
    '0 0 1 20 8.2v9.6a1.6 1.6 0 0 1-1.6 1.6H5.6A1.6 1.6 0 0 1 4 17.8z"/>'
    '<circle cx="12" cy="12.8" r="3.4"/></svg>';

const _railText = Color(0xFF4A4F57);
const _skeletonRailWidths = [70, 56, 64, 48, 72, 60, 52, 68, 58, 66, 50, 62];

/// Categories tab: a display-only search bar over a rail of top-level
/// categories (left; right in RTL) and the selected one's second-level groups
/// with their third-level tiles. Follows the website's
/// `categories/page-client.tsx`; data from `GET /api/products/categories`.
class CategoriesPage extends ConsumerStatefulWidget {
  const CategoriesPage({super.key});

  @override
  ConsumerState<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends ConsumerState<CategoriesPage> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(productCategoriesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const _SearchHeader(),
          Expanded(
            child: categories.when(
              loading: () => const _Skeleton(),
              error: (error, _) => ErrorState(
                failure: error is ApiFailure ? error : null,
                onRetry: () => ref.invalidate(productCategoriesProvider),
              ),
              data: (all) {
                final tree = buildCategoryTree(all);
                if (tree.isEmpty) {
                  return Align(
                    alignment: Alignment.topCenter,
                    child: EmptyState(
                      illustration: EmptyIllustration.orders,
                      caption: 'No data'.tr(),
                    ),
                  );
                }
                // The selection survives tab switches (the shell keeps this
                // state); if its category is gone (language change, reload)
                // the first one is selected.
                final selected = tree.firstWhere(
                  (node) => node.category.id == _selectedId,
                  orElse: () => tree.first,
                );
                return _Body(
                  tree: tree,
                  selected: selected,
                  onSelect: (node) =>
                      setState(() => _selectedId = node.category.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Display-only search bar: the bar opens Search, the camera image search.
class _SearchHeader extends StatelessWidget {
  const _SearchHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16.w,
        MediaQuery.paddingOf(context).top + 3,
        16.w,
        10.w,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.borderHairline)),
      ),
      child: Container(
        height: 40,
        padding: EdgeInsetsDirectional.only(start: 14.w, end: 1.w),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F3F5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: 'Enter product name/link'.tr(),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => const SearchRoute().push<void>(context),
                  child: Row(
                    children: [
                      SvgPicture.string(
                        _searchGlass,
                        width: 18.w,
                        height: 18.w,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Enter product name/link'.tr(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: const Color(0xFF9A9FA7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Upload image to search'.tr(),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => const SearchImageRoute().push<void>(context),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        shape: BoxShape.circle,
                      ),
                      child: SvgPicture.string(
                        _camera,
                        width: 17.w,
                        height: 17.w,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.tree,
    required this.selected,
    required this.onSelect,
  });

  final List<CategoryNode> tree;
  final CategoryNode selected;
  final ValueChanged<CategoryNode> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rail(
          child: Semantics(
            label: 'Categories'.tr(),
            container: true,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final node in tree)
                  _RailItem(
                    node: node,
                    selected: identical(node, selected),
                    onTap: () => onSelect(node),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            child: _Panel(
              // A new scroll view per category: it starts at the top.
              key: ValueKey(selected.category.id),
              node: selected,
            ),
          ),
        ),
      ],
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(width: 96.w, color: AppColors.surface, child: child);
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.node,
    required this.selected,
    required this.onTap,
  });

  final CategoryNode node;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: node.category.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          color: selected ? AppColors.background : Colors.transparent,
          padding: EdgeInsetsDirectional.fromSTEB(12.w, 8.w, 10.w, 8.w),
          alignment: AlignmentDirectional.centerStart,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: AlignmentDirectional.centerStart,
            children: [
              Text(
                node.category.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  height: 1.35,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.primary : _railText,
                ),
              ),
              if (selected)
                PositionedDirectional(
                  start: -12.w,
                  child: Container(
                    width: 4,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadiusDirectional.horizontal(
                        end: Radius.circular(3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The selected top-level category: one section per second-level category.
class _Panel extends StatelessWidget {
  const _Panel({super.key, required this.node});

  final CategoryNode node;

  @override
  Widget build(BuildContext context) {
    final padding = EdgeInsets.fromLTRB(14.w, 14.w, 14.w, 14.w);
    if (node.children.isEmpty) {
      return Padding(
        padding: padding,
        child: Text(
          'No sub-categories'.tr(),
          style: TextStyle(fontSize: 14.sp, color: AppColors.textMuted),
        ),
      );
    }
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < node.children.length; i++) ...[
            if (i > 0) SizedBox(height: 26.w),
            _Section(node: node.children[i]),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.node});

  final CategoryNode node;

  @override
  Widget build(BuildContext context) {
    final tiles = node.tiles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            node.category.name,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ),
        SizedBox(height: 14.w),
        for (var start = 0; start < tiles.length; start += 3) ...[
          if (start > 0) SizedBox(height: 18.w),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + 3; i++) ...[
                if (i > start) SizedBox(width: 10.w),
                Expanded(
                  child: i < tiles.length
                      ? _Tile(category: tiles[i])
                      : const SizedBox(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.category});

  final ProductCategory category;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: category.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The website opens `/category/<name>`, which searches products for
        // the name; like Home, the app passes the API's search keyword and the
        // category name.
        onTap: () => SearchResultsRoute(
          keyword: category.keyword,
          category: category.name,
        ).push<void>(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CategoryImage(url: category.imageUrl, size: 60),
            SizedBox(height: 7.w),
            Text(
              category.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.sp, height: 1.35, color: _railText),
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rail(
          child: Column(
            children: [
              for (final width in _skeletonRailWidths)
                Container(
                  height: 52,
                  padding: EdgeInsetsDirectional.only(start: 12.w),
                  alignment: AlignmentDirectional.centerStart,
                  child: SkeletonBox(width: width.toDouble(), height: 12),
                ),
            ],
          ),
        ),
        Expanded(
          child: ClipRect(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(14.w, 14.w, 14.w, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var g = 0; g < 3; g++) ...[
                    if (g > 0) SizedBox(height: 26.w),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SkeletonBox(width: 96, height: 13),
                    ),
                    SizedBox(height: 16.w),
                    for (var row = 0; row < 2; row++) ...[
                      if (row > 0) SizedBox(height: 18.w),
                      Row(
                        children: [
                          for (var i = 0; i < 3; i++) ...[
                            if (i > 0) SizedBox(width: 10.w),
                            const Expanded(child: _SkeletonTile()),
                          ],
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SkeletonBox(width: 60, height: 60.w, radius: 30),
        SizedBox(height: 8.w),
        const SkeletonBox(width: 52, height: 10, radius: 5),
      ],
    );
  }
}
