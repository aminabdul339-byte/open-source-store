import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../../gen/api.dart';
import '../../favorites/data/activity_paging.dart';

final browsingHistoryProvider =
    NotifierProvider.autoDispose<
      ActivityPaging<ListBrowsingHistoryResponse200DataItemsItem>,
      PagingState<int, ListBrowsingHistoryResponse200DataItemsItem>
    >(
      () => ActivityPaging((api, page) async {
        final data = (await api.browsingHistory.listBrowsingHistory(
          page: page,
          pageSize: 50,
        )).data;
        return (
          items: data.items,
          page: data.page,
          pageSize: data.pageSize,
          total: data.total,
        );
      }),
    );

/// API timestamps are epoch milliseconds. Preserve the API's newest-first
/// ordering and group using the customer's local calendar date, even when a
/// day continues on the next page.
Map<String, List<ListBrowsingHistoryResponse200DataItemsItem>>
groupHistoryByDate(
  Iterable<ListBrowsingHistoryResponse200DataItemsItem> items, {
  DateTime Function(int) localDateTime = DateTime.fromMillisecondsSinceEpoch,
}) {
  final days = <String, List<ListBrowsingHistoryResponse200DataItemsItem>>{};
  for (final item in items) {
    final date = localDateTime(item.lastViewedAt)
        .toIso8601String()
        .split('T')
        .first;
    days.putIfAbsent(date, () => []).add(item);
  }
  return days;
}
