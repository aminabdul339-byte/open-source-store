import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/wallet/models/transaction_page.dart';
import '../../../gen/workspace/models/wallet_transaction.dart';

part 'wallet_transactions.g.dart';

@riverpod
class WalletTransactions extends _$WalletTransactions {
  int _generation = 0;
  bool _refreshing = false;

  @override
  PagingState<int, WalletTransaction> build() => PagingState();

  Future<TransactionPage> _loadPage(int page) async {
    final wallet = ref.read(apiProvider).wallet;
    return (await guardApi(() => wallet.listWalletTransactions(page: page)))
        .data;
  }

  PagingState<int, WalletTransaction> _append(
    PagingState<int, WalletTransaction> current,
    TransactionPage result,
  ) => PagingState(
    pages: [...current.pages, result.items],
    keys: [...current.keys, result.page],
    hasNextPage: result.page * result.pageSize < result.total,
  );

  Future<void> fetchNextPage() async {
    final current = state;
    if (_refreshing || current.isLoading || !current.hasNextPage) return;
    final generation = _generation;
    state = current.copyWith(isLoading: true, error: null);
    try {
      final result = await _loadPage(current.nextIntPageKey);
      if (!ref.mounted || generation != _generation) return;
      state = _append(current, result);
    } on ApiFailure catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = current.copyWith(error: failure, isLoading: false);
    }
  }

  /// Reload page 1 while keeping the current rows visible during refresh.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    // A load-more response started before the refresh can no longer append.
    _generation++;
    try {
      final result = await _loadPage(1);
      if (ref.mounted) state = _append(PagingState(), result);
    } on ApiFailure catch (failure) {
      if (!ref.mounted) return;
      if (state.items.isNotEmpty) {
        state = state.copyWith(isLoading: false);
        rethrow;
      }
      state = PagingState(error: failure);
    } finally {
      _refreshing = false;
    }
  }
}
