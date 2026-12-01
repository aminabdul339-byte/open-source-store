import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/history/data/browsing_history.dart';
import 'package:jiyun_app_client/gen/api.dart';

ListBrowsingHistoryResponse200DataItemsItem _record(String id, DateTime date) =>
    ListBrowsingHistoryResponse200DataItemsItem(
      id: id,
      channel: '1688',
      productId: id,
      product: ListBrowsingHistoryResponse200DataItemsItemProduct(
        id: id,
        channel: '1688',
        title: const {},
        sourceUrl: null,
        images: const [],
        variants: const [],
        pricing: ListBrowsingHistoryResponse200DataItemsItemProductPricing
            .previewRequired,
      ),
      createdAt: 0,
      lastViewedAt: date.millisecondsSinceEpoch,
    );

void main() {
  test('uses the device calendar date and keeps server ordering', () {
    final first = _record('a', DateTime(2026, 11, 25, 23, 50));
    final second = _record('b', DateTime(2026, 11, 25, 0, 10));
    final older = _record('c', DateTime(2026, 11, 24, 23, 50));

    final days = groupHistoryByDate([first, second, older]);
    expect(days.keys, ['2026-11-25', '2026-11-24']);
    expect(days['2026-11-25'], [first, second]);
    expect(days['2026-11-24'], [older]);
  });

  test('a local midnight can put two UTC records on different days', () {
    final first = _record('a', DateTime.utc(2026, 11, 24, 15, 5));
    final second = _record('b', DateTime.utc(2026, 11, 24, 14, 55));

    final days = groupHistoryByDate(
      [first, second],
      localDateTime: (timestamp) => DateTime.fromMillisecondsSinceEpoch(
        timestamp,
        isUtc: true,
      ).add(const Duration(hours: 9)),
    );
    expect(days, {
      '2026-11-25': [first],
      '2026-11-24': [second],
    });
  });
}
