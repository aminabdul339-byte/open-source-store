// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_results.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Paged search results for one [SearchQuery] (infinite scroll; the website's
/// "See More" button is replaced by loading the next page on scroll).
///
/// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
/// render it; the first build is the empty state with `hasNextPage` true,
/// which makes the list ask for page 1.

@ProviderFor(SearchResults)
final searchResultsProvider = SearchResultsFamily._();

/// Paged search results for one [SearchQuery] (infinite scroll; the website's
/// "See More" button is replaced by loading the next page on scroll).
///
/// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
/// render it; the first build is the empty state with `hasNextPage` true,
/// which makes the list ask for page 1.
final class SearchResultsProvider
    extends $NotifierProvider<SearchResults, PagingState<int, SearchProduct>> {
  /// Paged search results for one [SearchQuery] (infinite scroll; the website's
  /// "See More" button is replaced by loading the next page on scroll).
  ///
  /// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
  /// render it; the first build is the empty state with `hasNextPage` true,
  /// which makes the list ask for page 1.
  SearchResultsProvider._({
    required SearchResultsFamily super.from,
    required SearchQuery super.argument,
  }) : super(
         retry: null,
         name: r'searchResultsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchResultsHash();

  @override
  String toString() {
    return r'searchResultsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SearchResults create() => SearchResults();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PagingState<int, SearchProduct> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PagingState<int, SearchProduct>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SearchResultsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchResultsHash() => r'482a43493a3413532586291d2fd539cc2d2c421a';

/// Paged search results for one [SearchQuery] (infinite scroll; the website's
/// "See More" button is replaced by loading the next page on scroll).
///
/// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
/// render it; the first build is the empty state with `hasNextPage` true,
/// which makes the list ask for page 1.

final class SearchResultsFamily extends $Family
    with
        $ClassFamilyOverride<
          SearchResults,
          PagingState<int, SearchProduct>,
          PagingState<int, SearchProduct>,
          PagingState<int, SearchProduct>,
          SearchQuery
        > {
  SearchResultsFamily._()
    : super(
        retry: null,
        name: r'searchResultsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Paged search results for one [SearchQuery] (infinite scroll; the website's
  /// "See More" button is replaced by loading the next page on scroll).
  ///
  /// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
  /// render it; the first build is the empty state with `hasNextPage` true,
  /// which makes the list ask for page 1.

  SearchResultsProvider call(SearchQuery query) =>
      SearchResultsProvider._(argument: query, from: this);

  @override
  String toString() => r'searchResultsProvider';
}

/// Paged search results for one [SearchQuery] (infinite scroll; the website's
/// "See More" button is replaced by loading the next page on scroll).
///
/// The state is an `infinite_scroll_pagination` [PagingState] so the grid can
/// render it; the first build is the empty state with `hasNextPage` true,
/// which makes the list ask for page 1.

abstract class _$SearchResults
    extends $Notifier<PagingState<int, SearchProduct>> {
  late final _$args = ref.$arg as SearchQuery;
  SearchQuery get query => _$args;

  PagingState<int, SearchProduct> build(SearchQuery query);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              PagingState<int, SearchProduct>,
              PagingState<int, SearchProduct>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                PagingState<int, SearchProduct>,
                PagingState<int, SearchProduct>
              >,
              PagingState<int, SearchProduct>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
