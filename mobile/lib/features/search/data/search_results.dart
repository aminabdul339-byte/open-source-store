import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import 'search_product.dart';
import 'search_query.dart';
import 'search_repository.dart';

part 'search_results.g.dart';

/// Paged search results for one [SearchQuery] (infinite scroll; the website's
/// "See More" button is replaced by loading the next page on scroll).
///
/// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
/// render it; the first build is the empty state with `hasNextPage` true,
/// which makes the list ask for page 1.
@riverpod
class SearchResults extends _$SearchResults {
  /// Bumped by [refresh]; answers of older requests are dropped.
  int _generation = 0;

  @override
  PagingState<int, SearchProduct> build(SearchQuery query) =>
      PagingState<int, SearchProduct>();

  /// Loads the next page; also the retry after a failed page (clears the
  /// error first). A request already in flight is not duplicated.
  Future<void> fetchNextPage() async {
    final current = state;
    if (current.isLoading || !current.hasNextPage) return;
    final generation = _generation;
    final page = current.nextIntPageKey;
    state = current.copyWith(isLoading: true, error: null);
    try {
      final result = await ref
          .read(searchRepositoryProvider)
          .search(query, page);
      if (!ref.mounted || generation != _generation) return;
      final now = state;
      state = now.copyWith(
        pages: [...now.pages, result.items],
        keys: [...now.keys, page],
        hasNextPage: result.hasMore,
        isLoading: false,
        error: null,
      );
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(isLoading: false, error: mapApiError(error));
    }
  }

  /// Pull to refresh: reloads the first page and replaces the list when it
  /// arrives (the old items stay meanwhile). Throws the `ApiFailure` when it
  /// fails and there are items to keep; with nothing shown, the failure is
  /// the screen's error state.
  Future<void> refresh() async {
    final generation = ++_generation;
    if (state.pages.isEmpty) {
      state = PagingState<int, SearchProduct>();
      return fetchNextPage();
    }
    try {
      final result = await ref.read(searchRepositoryProvider).search(query, 1);
      if (!ref.mounted || generation != _generation) return;
      state = PagingState<int, SearchProduct>(
        pages: [result.items],
        keys: const [1],
        hasNextPage: result.hasMore,
      );
    } on Object catch (error) {
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(isLoading: false);
      }
      throw mapApiError(error);
    }
  }
}
