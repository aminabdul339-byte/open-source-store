import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/api.dart';
import '../../shared/list/list_footer.dart';
import '../../shared/list/refresh_header.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_network_image.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../search/data/search_product.dart';
import '../shop/data/shop_query.dart';
import 'data/browsing_history.dart';
import 'widgets/history_layout.dart';
import 'widgets/history_skeleton.dart';

typedef _HistoryRow = ({
  String? date,
  List<ListBrowsingHistoryResponse200DataItemsItem> items,
  bool lastInDay,
});

const _panelHeight = 600.0;
const _panelPadding = 16;

class BrowsingHistoryPage extends ConsumerWidget {
  const BrowsingHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider) is SignedIn;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Browsing history'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const MeRoute().go(context);
              }
            },
          ),
          if (signedIn)
            const Expanded(child: SafeArea(top: false, child: _HistoryList())),
        ],
      ),
    );
  }
}

class _HistoryList extends ConsumerWidget {
  const _HistoryList();

  PagingState<int, _HistoryRow> _rows(
    PagingState<int, ListBrowsingHistoryResponse200DataItemsItem> state,
  ) {
    final days = groupHistoryByDate(state.items);
    // Present all loaded rows as one page so a date can continue across
    // API pages without leaving a partial row in the middle of a day.
    return PagingState(
      pages: [
        if (state.pages.isNotEmpty)
          [
            for (final MapEntry(key: date, value: items) in days.entries)
              for (var start = 0; start < items.length; start += historyColumns)
                (
                  date: start == 0 ? date : null,
                  items: items.sublist(
                    start,
                    math.min(start + historyColumns, items.length),
                  ),
                  lastInDay: start + historyColumns >= items.length,
                ),
          ],
      ],
      keys: [if (state.pages.isNotEmpty) 1],
      error: state.error,
      hasNextPage: state.hasNextPage,
      isLoading: state.isLoading,
    );
  }

  BoxDecoration get _panelDecoration => BoxDecoration(
    color: AppColors.background,
    borderRadius: BorderRadius.circular(8.w),
  );

  Widget _panel(Widget child) => Container(
    decoration: _panelDecoration,
    constraints: const BoxConstraints(minHeight: _panelHeight),
    padding: EdgeInsets.all(_panelPadding.w),
    alignment: Alignment.topCenter,
    child: child,
  );

  Widget _listing(
    BuildContext context,
    IndexedWidgetBuilder itemBuilder,
    int itemCount,
    WidgetBuilder? footer,
  ) => SliverMainAxisGroup(
    slivers: [
      SliverLayoutBuilder(
        builder: (context, panelConstraints) => DecoratedSliver(
          decoration: _panelDecoration,
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.all(_panelPadding.w),
                sliver: SliverList.builder(
                  itemBuilder: itemBuilder,
                  itemCount: itemCount,
                ),
              ),
              SliverLayoutBuilder(
                builder: (context, constraints) {
                  final panelExtent =
                      constraints.precedingScrollExtent -
                      panelConstraints.precedingScrollExtent;
                  return SliverToBoxAdapter(
                    child: SizedBox(
                      height: (_panelHeight - panelExtent).clamp(
                        0.0,
                        _panelHeight,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      if (footer != null) SliverToBoxAdapter(child: footer(context)),
    ],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(browsingHistoryProvider);
    final rows = _rows(state);
    final language = ref.watch(contentLocaleProvider);
    final paging = ref.read(browsingHistoryProvider.notifier);
    void fetch() => unawaited(paging.fetchNextPage());

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(
          onRefresh: () async {
            try {
              await paging.refresh();
            } on ApiFailure catch (failure) {
              if (context.mounted) {
                ref.read(toasterProvider).error(failure.message);
              }
            }
          },
          refreshTriggerPullDistance: 80,
          refreshIndicatorExtent: refreshHeaderExtent,
          builder: buildRefreshHeader,
        ),
        SliverPadding(
          padding: EdgeInsets.all(8.w),
          sliver: PagedLayoutBuilder<int, _HistoryRow>(
            state: rows,
            fetchNextPage: fetch,
            layoutProtocol: PagedLayoutProtocol.sliver,
            shrinkWrapFirstPageIndicators:
                rows.status != PagingStatus.firstPageError,
            loadingListingBuilder: _listing,
            errorListingBuilder: _listing,
            completedListingBuilder: _listing,
            builderDelegate: PagedChildBuilderDelegate<_HistoryRow>(
              itemBuilder: (_, row, _) =>
                  _ThumbnailRow(row: row, language: language),
              firstPageProgressIndicatorBuilder: (_) =>
                  _panel(const HistorySkeleton()),
              firstPageErrorIndicatorBuilder: (_, error) => _panel(
                ErrorState(failure: error as ApiFailure, onRetry: fetch),
              ),
              noItemsFoundIndicatorBuilder: (_) =>
                  _panel(const _HistoryEmpty()),
              newPageProgressIndicatorBuilder: (_) =>
                  const ListFooter.loading(),
              newPageErrorIndicatorBuilder: (_, error) => ListFooter.error(
                onRetry: fetch,
                failure: error as ApiFailure,
              ),
              noMoreItemsIndicatorBuilder: (_) => const ListFooter.end(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ThumbnailRow extends StatelessWidget {
  const _ThumbnailRow({required this.row, required this.language});

  final _HistoryRow row;
  final String language;

  @override
  Widget build(BuildContext context) {
    final date = row.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (date != null)
          Padding(
            padding: historyDatePadding,
            child: Semantics(
              header: true,
              child: Text(
                date,
                textDirection: TextDirection.ltr,
                style: historyDateStyle,
              ),
            ),
          ),
        Row(
          spacing: historyThumbnailGap.w,
          children: [
            for (var column = 0; column < historyColumns; column++)
              Expanded(
                child: column < row.items.length
                    ? _thumbnail(context, row.items[column])
                    : const SizedBox.shrink(),
              ),
          ],
        ),
        SizedBox(
          height: (row.lastInDay ? historyDayGap : historyThumbnailGap).w,
        ),
      ],
    );
  }

  Widget _thumbnail(
    BuildContext context,
    ListBrowsingHistoryResponse200DataItemsItem item,
  ) {
    final channel = shopChannel(item.channel);
    final title = localizedText(item.product.title, language);
    final label = title.isEmpty ? item.productId : title;
    final image = AspectRatio(
      aspectRatio: 1,
      child: AppNetworkImage(
        url: item.product.images.firstOrNull,
        radius: historyThumbnailRadius.w,
      ),
    );
    return Semantics(
      label: label,
      image: channel == null,
      link: channel != null,
      child: channel == null
          ? image
          : InkWell(
              borderRadius: BorderRadius.circular(historyThumbnailRadius.w),
              onTap: () => ProductRoute(
                channel: channel,
                id: item.productId,
              ).push<void>(context),
              child: image,
            ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      EmptyState(
        illustration: EmptyIllustration.history,
        caption: 'No browsing history'.tr(),
      ),
      SizedBox(height: 14.w),
      FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500),
        ),
        onPressed: () => const HomeRoute().go(context),
        child: Text('Keep shopping'.tr()),
      ),
    ],
  );
}
