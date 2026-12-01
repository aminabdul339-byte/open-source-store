import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart'
    as isp;

import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/skeleton_box.dart';
import 'list_footer.dart';
import 'refresh_header.dart';

// One import for callers: the package's paging types, minus its own (clashing)
// PagedListView.
export 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart'
    hide PagedListView;

/// The one paginated list: first-load skeleton, empty state, error + retry,
/// infinite scroll with "Loading more…" / "No more", and pull to refresh.
///
/// The paging state lives with the caller (usually a Riverpod notifier or an
/// `infinite_scroll_pagination` `PagingController`):
///
/// * [state] is the current `PagingState`.
/// * [fetchNextPage] fetches the next page. It is also the retry action, so it
///   must clear `state.error` before fetching (`PagingController.fetchNextPage`
///   does).
/// * [onRefresh] reloads from the first page; the pull-to-refresh header stays
///   open until the returned future completes.
///
/// Scrolls with iOS-style bouncing physics on every platform so the pull
/// gesture behaves the same on Android.
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    super.key,
    required this.state,
    required this.fetchNextPage,
    required this.onRefresh,
    required this.itemBuilder,
    this.firstLoadBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.leadingSliver,
    this.shrinkWrapFirstPageIndicators = false,
    this.emptyIllustration = EmptyIllustration.orders,
    this.emptyCaption,
    this.separatorBuilder,
    this.padding,
    this.controller,
  });

  final isp.PagingState<Object, T> state;
  final VoidCallback fetchNextPage;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Shown while the first page loads. Defaults to a few skeleton cards.
  final WidgetBuilder? firstLoadBuilder;

  /// Shown when the first page is empty. Defaults to [EmptyState] built from
  /// [emptyIllustration] and [emptyCaption].
  final WidgetBuilder? emptyBuilder;

  /// Shown when the first page fails. Defaults to [ErrorState]; [retry]
  /// re-requests the page.
  final Widget Function(BuildContext context, Object error, VoidCallback retry)?
  errorBuilder;

  /// Optional scroll content between the refresh header and the list.
  final Widget? leadingSliver;

  final bool shrinkWrapFirstPageIndicators;

  final EmptyIllustration emptyIllustration;
  final String? emptyCaption;
  final IndexedWidgetBuilder? separatorBuilder;

  /// Defaults to the canvas list padding (12 sides, 28 bottom).
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;

  static ApiFailure? _failure(Object error) =>
      error is ApiFailure ? error : null;

  @override
  Widget build(BuildContext context) {
    final delegate = isp.PagedChildBuilderDelegate<T>(
      itemBuilder: itemBuilder,
      firstPageProgressIndicatorBuilder:
          firstLoadBuilder ?? (_) => const _DefaultSkeleton(),
      noItemsFoundIndicatorBuilder:
          emptyBuilder ??
          (context) => EmptyState(
            illustration: emptyIllustration,
            caption: emptyCaption ?? 'No data'.tr(),
          ),
      firstPageErrorIndicatorBuilder: (context, error) =>
          errorBuilder?.call(context, error, fetchNextPage) ??
          ErrorState(failure: _failure(error), onRetry: fetchNextPage),
      newPageProgressIndicatorBuilder: (_) => const ListFooter.loading(),
      newPageErrorIndicatorBuilder: (context, error) =>
          ListFooter.error(onRetry: fetchNextPage, failure: _failure(error)),
      noMoreItemsIndicatorBuilder: (_) => const ListFooter.end(),
    );
    final separator = separatorBuilder;
    final shrinkWrapIndicators =
        shrinkWrapFirstPageIndicators &&
        state.status != isp.PagingStatus.firstPageError;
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
        ?leadingSliver,
        SliverPadding(
          padding:
              padding ?? EdgeInsetsDirectional.fromSTEB(12.w, 12.w, 12.w, 28.w),
          sliver: separator == null
              ? isp.PagedSliverList<Object, T>(
                  state: state,
                  fetchNextPage: fetchNextPage,
                  builderDelegate: delegate,
                  shrinkWrapFirstPageIndicators: shrinkWrapIndicators,
                )
              : isp.PagedSliverList<Object, T>.separated(
                  state: state,
                  fetchNextPage: fetchNextPage,
                  builderDelegate: delegate,
                  separatorBuilder: separator,
                  shrinkWrapFirstPageIndicators: shrinkWrapIndicators,
                ),
        ),
      ],
    );
  }
}

class _DefaultSkeleton extends StatelessWidget {
  const _DefaultSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Loading more…'.tr(),
      child: Column(
        children: [
          for (var i = 0; i < 4; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 12.w),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SkeletonBox(width: 112, height: 16),
                          SizedBox(width: 8.w),
                          SkeletonBox(width: 96, height: 12),
                        ],
                      ),
                      SizedBox(height: 12.w),
                      const SkeletonBox(height: 12),
                      SizedBox(height: 8.w),
                      FractionallySizedBox(
                        widthFactor: 0.8,
                        child: const SkeletonBox(height: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
