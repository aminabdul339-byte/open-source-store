import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/list/paged_grid_view.dart';
import '../../shared/widgets/product_card.dart';
import 'data/search_image.dart';
import 'data/search_product.dart';
import 'data/search_query.dart';
import 'data/search_results.dart';
import 'widgets/search_filter_sheet.dart';
import 'widgets/search_header.dart';
import 'widgets/search_sort_bar.dart';
import 'widgets/search_source_tabs.dart';
import 'widgets/search_states.dart';

/// Search results (canvas Search / SearchImage): "Searching … here's what we
/// found", the 1688 / Taobao / Weidian tabs and a two-column grid with
/// skeleton, pull to refresh and infinite scroll. Image results also have the
/// sort row and the Filter sheet. The header bar is display-only and opens the
/// Search page.
class SearchResultsPage extends ConsumerStatefulWidget {
  const SearchResultsPage({super.key, this.keyword, this.img, this.category});

  /// Search term; for a category entry, the API's search keyword for it.
  final String? keyword;

  /// Upload id (or https URL) of the picture being searched.
  final String? img;

  /// Name of the category the keyword came from, shown instead of it.
  final String? category;

  @override
  ConsumerState<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends ConsumerState<SearchResultsPage> {
  SearchChannel _channel = SearchChannel.alibaba1688;
  SearchRefinements _refinements = SearchRefinements.none;

  bool get _isImage => (widget.img ?? '').isNotEmpty;

  /// The term shown in the bar and the "Searching" line.
  String get _shownTerm {
    final category = widget.category?.trim() ?? '';
    return category.isNotEmpty ? category : (widget.keyword ?? '').trim();
  }

  SearchQuery get _query => SearchQuery(
    keyword: widget.keyword ?? '',
    img: widget.img ?? '',
    channel: _channel,
    refinements: _isImage ? _refinements : SearchRefinements.none,
    language: ref.read(contentLocaleProvider),
  );

  Future<void> _refresh(SearchQuery query) async {
    try {
      await ref.read(searchResultsProvider(query).notifier).refresh();
    } on ApiFailure catch (failure) {
      ref.read(toasterProvider).error(failure.message);
    }
  }

  Future<void> _openFilter() async {
    final next = await showSearchFilterSheet(context, _refinements);
    if (next != null && mounted) setState(() => _refinements = next);
  }

  void _openProduct(String channel, String id) =>
      unawaited(ProductRoute(channel: channel, id: id).push<void>(context));

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the app language changes (titles are translated by it).
    ref.watch(contentLocaleProvider);
    final query = _query;
    final state = ref.watch(searchResultsProvider(query));
    final notifier = ref.read(searchResultsProvider(query).notifier);
    final rate = ref.watch(displayCurrencyProvider);
    final term = _shownTerm;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          SearchHeader(
            pill: SearchDisplayPill(
              text: _isImage ? '' : term,
              placeholder: 'Product Name'.tr(),
              onEdit: () =>
                  SearchRoute(q: _isImage || term.isEmpty ? null : term)
                      .push<void>(context),
              onCamera: () => const SearchImageRoute().push<void>(context),
            ),
          ),
          _Searching(term: term, img: widget.img),
          SearchSourceTabs(
            selected: _channel,
            onSelect: (channel) => setState(() => _channel = channel),
          ),
          if (_isImage)
            SearchSortBar(
              refinements: _refinements,
              onSort: (sort) => setState(
                () => _refinements = _refinements.copyWith(sort: sort),
              ),
              onFilter: _openFilter,
            ),
          Expanded(
            child: PagedGridView<SearchProduct>(
              // A new key per query restarts the scroll position.
              key: ValueKey(query),
              state: state,
              fetchNextPage: () => unawaited(notifier.fetchNextPage()),
              onRefresh: () => _refresh(query),
              padding: EdgeInsetsDirectional.fromSTEB(12.w, 14.w, 12.w, 12.w),
              endLabel: 'No more products'.tr(),
              firstLoadBuilder: (_) => const SearchGridSkeleton(),
              emptyBuilder: (_) => const SearchEmptyState(),
              itemBuilder: (context, product, index) => ProductCard(
                title: product.title,
                imageUrl: product.imageUrl,
                priceCnyCents: product.priceCnyCents,
                platform: product.channel.isEmpty
                    ? _channel.apiValue
                    : product.channel,
                rate: rate,
                onTap: () => _openProduct(
                  product.channel.isEmpty ? _channel.apiValue : product.channel,
                  product.id,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// `Searching "term" … here's what we found`, with the picture's thumbnail
/// instead of the term for an image search.
class _Searching extends ConsumerWidget {
  const _Searching({required this.term, required this.img});

  final String term;
  final String? img;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = TextStyle(
      fontSize: 13.sp,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    );
    final hasImage = (img ?? '').isNotEmpty;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 4.w, 16.w, 6.w),
      child: SizedBox(
        width: double.infinity,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${'Searching'.tr()} '),
              if (hasImage)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _Thumb(img: img!),
                )
              else if (term.isNotEmpty)
                TextSpan(
                  text: '"$term"',
                  style: const TextStyle(color: AppColors.primary),
                ),
              TextSpan(text: ' ${"… here's what we found".tr()}'),
            ],
          ),
          style: style,
          textAlign: TextAlign.start,
        ),
      ),
    );
  }
}

class _Thumb extends ConsumerWidget {
  const _Thumb({required this.img});

  final String img;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUrl = RegExp('^https?://', caseSensitive: false).hasMatch(img);
    final bytes = isUrl
        ? null
        : ref.watch(searchImagePreviewProvider(img)).value;
    final side = 26.w;
    const blank = SizedBox.shrink();
    final Widget image = isUrl
        ? Image.network(
            img,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => blank,
          )
        : bytes == null || bytes.isEmpty
        ? blank
        : Image.memory(
            bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => blank,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: side,
            height: side,
            child: ColoredBox(
              color: AppColors.placeholderSurface,
              child: image,
            ),
          ),
        ),
      ),
    );
  }
}
