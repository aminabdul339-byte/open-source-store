import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/api.dart';

typedef ActivityPage<T> = ({List<T> items, int page, int pageSize, int total});

/// Paging for the three saved activity lists, which use the same page/total
/// contract. A page-one refresh supersedes any older load-more request.
class ActivityPaging<T> extends Notifier<PagingState<int, T>> {
  ActivityPaging(this._load);

  final Future<ActivityPage<T>> Function(Api api, int page) _load;
  int _generation = 0;
  bool _refreshing = false;

  @override
  PagingState<int, T> build() {
    ref.watch(sessionProvider);
    ref.watch(apiProvider);
    _generation++;
    _refreshing = false;
    return PagingState();
  }

  Future<ActivityPage<T>> _loadPage(int page) {
    final api = ref.read(apiProvider);
    return guardApi(() => _load(api, page));
  }

  bool _isCurrent(int generation) => ref.mounted && generation == _generation;

  PagingState<int, T> _append(
    PagingState<int, T> state,
    ActivityPage<T> page,
  ) => PagingState(
    pages: [...state.pages, page.items],
    keys: [...state.keys, page.page],
    hasNextPage: page.page * page.pageSize < page.total,
  );

  Future<void> fetchNextPage() async {
    final current = state;
    if (_refreshing || current.isLoading || !current.hasNextPage) return;
    final generation = _generation;
    state = current.copyWith(isLoading: true, error: null);
    try {
      final result = await _loadPage(current.nextIntPageKey);
      if (_isCurrent(generation)) state = _append(current, result);
    } on ApiFailure catch (failure) {
      if (_isCurrent(generation)) {
        state = current.copyWith(isLoading: false, error: failure);
      }
    }
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    final generation = ++_generation;
    try {
      final result = await _loadPage(1);
      if (_isCurrent(generation)) state = _append(PagingState(), result);
    } on ApiFailure catch (failure) {
      if (!_isCurrent(generation)) return;
      if (state.items.isNotEmpty) {
        state = state.copyWith(isLoading: false);
        rethrow;
      }
      state = PagingState(error: failure);
    } finally {
      if (_isCurrent(generation)) _refreshing = false;
    }
  }
}
