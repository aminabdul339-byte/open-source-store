import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/features/search/data/search_history.dart';

import '../../support/prefs.dart';

void main() {
  group('addToSearchHistory', () {
    test('newest first, trimmed', () {
      expect(addToSearchHistory(['a'], '  b '), ['b', 'a']);
    });

    test('a repeated term moves to the front instead of duplicating', () {
      expect(addToSearchHistory(['c', 'b', 'a'], 'a'), ['a', 'c', 'b']);
    });

    test('exact match only (case matters, like the website)', () {
      expect(addToSearchHistory(['Shoes'], 'shoes'), ['shoes', 'Shoes']);
    });

    test('blank terms change nothing', () {
      final history = ['a'];
      expect(identical(addToSearchHistory(history, '   '), history), isTrue);
    });

    test('keeps at most $searchHistoryLimit terms, dropping the oldest', () {
      var history = <String>[];
      for (var i = 0; i < 15; i++) {
        history = addToSearchHistory(history, 'term $i');
      }
      expect(history, hasLength(searchHistoryLimit));
      expect(history.first, 'term 14');
      expect(history.last, 'term 5');
    });
  });

  group('searchHistoryProvider', () {
    Future<ProviderContainer> container([List<String>? saved]) async {
      final prefs = await testPrefs({PrefKeys.searchHistory: ?saved});
      final c = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test(
      'starts from the saved list, ignoring blanks and the extra tail',
      () async {
        final c = await container([
          for (var i = 0; i < 12; i++) 'saved $i',
          ' ',
        ]);
        final history = c.read(searchHistoryProvider);
        expect(history, hasLength(searchHistoryLimit));
        expect(history.first, 'saved 0');
      },
    );

    test('add persists and orders; clear empties it', () async {
      final c = await container(['old']);
      final notifier = c.read(searchHistoryProvider.notifier);
      await notifier.add('new');
      await notifier.add('old');
      expect(c.read(searchHistoryProvider), ['old', 'new']);
      expect(c.read(prefsProvider).getStringList(PrefKeys.searchHistory), [
        'old',
        'new',
      ]);

      await notifier.clear();
      expect(c.read(searchHistoryProvider), isEmpty);
      expect(
        c.read(prefsProvider).getStringList(PrefKeys.searchHistory),
        isNull,
      );
    });

    test('a new container reads what the last one saved', () async {
      final c = await container();
      await c.read(searchHistoryProvider.notifier).add('kept');
      final next = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(c.read(prefsProvider))],
      );
      addTearDown(next.dispose);
      expect(next.read(searchHistoryProvider), ['kept']);
    });
  });
}
