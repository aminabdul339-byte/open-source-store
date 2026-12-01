import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';
import 'package:jiyun_app_client/features/search/data/search_results.dart';

import 'search_test_support.dart';

const _query = SearchQuery(keyword: 'shoes', language: 'en');

void main() {
  late FakeSearchRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeSearchRepository();
    container = ProviderContainer(
      overrides: [searchRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  PagingState<int, dynamic> state() =>
      container.read(searchResultsProvider(_query));
  SearchResults notifier() =>
      container.read(searchResultsProvider(_query).notifier);

  test('starts empty, ready to load page 1', () {
    expect(state().pages, isEmpty);
    expect(state().hasNextPage, isTrue);
    expect(state().isLoading, isFalse);
    expect(state().status, PagingStatus.loadingFirstPage);
  });

  test('pages append in order; the last page ends the list', () async {
    repository
      ..complete(_query, 1, fakePage(0, 20))
      ..complete(_query, 2, fakePage(20, 5, hasMore: false));
    await notifier().fetchNextPage();
    expect(state().items, hasLength(20));
    expect(state().hasNextPage, isTrue);
    expect(state().status, PagingStatus.ongoing);

    await notifier().fetchNextPage();
    expect(state().items, hasLength(25));
    expect(state().keys, [1, 2]);
    expect(state().status, PagingStatus.completed);

    // Nothing left to ask for.
    await notifier().fetchNextPage();
    expect(repository.requests.map((r) => r.page), [1, 2]);
  });

  test('a page in flight is not requested twice', () async {
    final first = notifier().fetchNextPage();
    final second = notifier().fetchNextPage();
    expect(repository.requests, hasLength(1));
    repository.complete(_query, 1, fakePage(0, 20));
    await Future.wait([first, second]);
    expect(state().items, hasLength(20));
  });

  test('an empty first page is "no products found"', () async {
    repository.complete(_query, 1, fakePage(0, 0, hasMore: false));
    await notifier().fetchNextPage();
    expect(state().status, PagingStatus.noItemsFound);
  });

  test('a failed first page is an error state; retry loads it', () async {
    repository.fail(_query, 1, const NetworkFailure());
    await notifier().fetchNextPage();
    expect(state().status, PagingStatus.firstPageError);
    expect(state().error, isA<NetworkFailure>());

    repository
      ..forget(_query, 1)
      ..complete(_query, 1, fakePage(0, 20));
    await notifier().fetchNextPage();
    expect(state().error, isNull);
    expect(state().items, hasLength(20));
  });

  test('a failed next page keeps the items and retries that page', () async {
    repository
      ..complete(_query, 1, fakePage(0, 20))
      ..fail(_query, 2, const TimeoutFailure());
    await notifier().fetchNextPage();
    await notifier().fetchNextPage();
    expect(state().items, hasLength(20));
    expect(state().status, PagingStatus.subsequentPageError);

    repository
      ..forget(_query, 2)
      ..complete(_query, 2, fakePage(20, 20, hasMore: false));
    await notifier().fetchNextPage();
    expect(state().items, hasLength(40));
    expect(state().status, PagingStatus.completed);
  });

  test('unexpected errors are mapped to ApiFailure', () async {
    repository.fail(_query, 1, StateError('boom'));
    await notifier().fetchNextPage();
    expect(state().error, isA<UnknownFailure>());
  });

  group('refresh', () {
    test('replaces the list with the new first page', () async {
      repository
        ..complete(_query, 1, fakePage(0, 20))
        ..complete(_query, 2, fakePage(20, 20));
      await notifier().fetchNextPage();
      await notifier().fetchNextPage();
      expect(state().items, hasLength(40));

      repository
        ..forget(_query, 1)
        ..complete(_query, 1, fakePage(100, 20, hasMore: false));
      await notifier().refresh();
      expect(state().items, hasLength(20));
      expect(state().items.first.id, 'p100');
      expect(state().keys, [1]);
      expect(state().status, PagingStatus.completed);
    });

    test('keeps the old items and reports the failure', () async {
      repository.complete(_query, 1, fakePage(0, 20));
      await notifier().fetchNextPage();

      repository
        ..forget(_query, 1)
        ..fail(_query, 1, const NetworkFailure());
      await expectLater(notifier().refresh(), throwsA(isA<NetworkFailure>()));
      expect(state().items, hasLength(20));
      expect(state().isLoading, isFalse);
    });

    test('with nothing shown it is a plain reload', () async {
      repository.fail(_query, 1, const NetworkFailure());
      await notifier().fetchNextPage();
      repository
        ..forget(_query, 1)
        ..complete(_query, 1, fakePage(0, 20));
      await notifier().refresh();
      expect(state().items, hasLength(20));
    });

    test('a page that answers after a refresh is dropped', () async {
      repository.complete(_query, 1, fakePage(0, 20));
      await notifier().fetchNextPage();
      final stale = notifier().fetchNextPage(); // page 2, still waiting

      repository
        ..forget(_query, 1)
        ..complete(_query, 1, fakePage(100, 20));
      await notifier().refresh();
      repository.complete(_query, 2, fakePage(20, 20));
      await stale;

      expect(state().items.first.id, 'p100');
      expect(state().items, hasLength(20));
      expect(state().keys, [1]);
    });
  });

  test('each query has its own list', () async {
    const other = SearchQuery(
      keyword: 'shoes',
      channel: SearchChannel.taobao,
      language: 'en',
    );
    repository
      ..complete(_query, 1, fakePage(0, 20))
      ..complete(other, 1, fakePage(500, 3, hasMore: false));
    await notifier().fetchNextPage();
    await container.read(searchResultsProvider(other).notifier).fetchNextPage();
    expect(state().items, hasLength(20));
    expect(container.read(searchResultsProvider(other)).items, hasLength(3));
  });
}
