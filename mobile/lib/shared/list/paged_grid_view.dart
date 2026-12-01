import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart'
    as isp;

import '../../core/api/api_failure.dart';
import '../../core/theme/scale.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import 'list_footer.dart';
import 'refresh_header.dart';

class _Row<T> {
  const _Row(this.startIndex, this.items);

  final int startIndex;
  final List<T> items;
}

/// [PagedListView]'s sibling for card grids: the same first-load skeleton,
/// empty state, error + retry, "Loading more…" / end line and pull to
/// refresh, with [columns] cards per row.
///
/// Rows (not a masonry) keep cards aligned like the canvas grid: every row
/// is as tall as its tallest card, and cards size themselves (text may wrap).
/// A page is split into rows on its own, so pages should hold a multiple of
/// [columns] items.
class PagedGridView<T> extends StatelessWidget {
  const PagedGridView({
    super.key,
    required this.state,
    required this.fetchNextPage,
    required this.onRefresh,
    required this.itemBuilder,
    this.columns = 2,
    this.columnSpacing = 10,
    this.rowSpacing = 16,
    this.firstLoadBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.emptyCaption,
    this.endLabel,
    this.padding,
    this.controller,
  });

  final isp.PagingState<Object, T> state;
  final VoidCallback fetchNextPage;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final int columns;

  /// Canvas pixels (scaled with `.w`).
  final double columnSpacing;
  final double rowSpacing;

  final WidgetBuilder? firstLoadBuilder;
  final WidgetBuilder? emptyBuilder;
  final Widget Function(BuildContext context, Object error, VoidCallback retry)?
  errorBuilder;
  final String? emptyCaption;

  /// Text of the end line; defaults to "No more".
  final String? endLabel;

  /// Defaults to the canvas grid padding (12 sides, 28 bottom).
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;

  static ApiFailure? _failure(Object error) =>
      error is ApiFailure ? error : null;

  isp.PagingState<Object, _Row<T>> _rows() {
    var count = 0;
    final pages = <List<_Row<T>>>[];
    for (final page in state.pages) {
      final rows = <_Row<T>>[];
      for (var i = 0; i < page.length; i += columns) {
        final end = i + columns < page.length ? i + columns : page.length;
        rows.add(_Row(count + i, page.sublist(i, end)));
      }
      count += page.length;
      pages.add(rows);
    }
    return isp.PagingState<Object, _Row<T>>(
      pages: pages,
      keys: state.keys,
      error: state.error,
      hasNextPage: state.hasNextPage,
      isLoading: state.isLoading,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gap = columnSpacing.w;
    final delegate = isp.PagedChildBuilderDelegate<_Row<T>>(
      itemBuilder: (context, row, index) => Padding(
        padding: EdgeInsets.only(bottom: rowSpacing.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) SizedBox(width: gap),
              Expanded(
                child: column < row.items.length
                    ? itemBuilder(
                        context,
                        row.items[column],
                        row.startIndex + column,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
      firstPageProgressIndicatorBuilder:
          firstLoadBuilder ?? (_) => const SizedBox.shrink(),
      noItemsFoundIndicatorBuilder:
          emptyBuilder ??
          (context) => EmptyState(
            illustration: EmptyIllustration.orders,
            caption: emptyCaption ?? 'No data'.tr(),
          ),
      firstPageErrorIndicatorBuilder: (context, error) =>
          errorBuilder?.call(context, error, fetchNextPage) ??
          ErrorState(failure: _failure(error), onRetry: fetchNextPage),
      newPageProgressIndicatorBuilder: (_) => const ListFooter.loading(),
      newPageErrorIndicatorBuilder: (context, error) =>
          ListFooter.error(onRetry: fetchNextPage, failure: _failure(error)),
      noMoreItemsIndicatorBuilder: (_) => ListFooter.end(endLabel: endLabel),
    );
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(
          onRefresh: onRefresh,
          refreshTriggerPullDistance: 80,
          refreshIndicatorExtent: refreshHeaderExtent,
          builder: buildRefreshHeader,
        ),
        SliverPadding(
          padding:
              padding ?? EdgeInsetsDirectional.fromSTEB(12.w, 12.w, 12.w, 12.w),
          sliver: isp.PagedSliverList<Object, _Row<T>>(
            state: _rows(),
            fetchNextPage: fetchNextPage,
            builderDelegate: delegate,
          ),
        ),
      ],
    );
  }
}
