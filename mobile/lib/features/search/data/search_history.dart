import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/prefs/prefs.dart';

part 'search_history.g.dart';

/// Most recent searches kept on the device (the website keeps 10:
/// `use-product-search.ts`).
const searchHistoryLimit = 10;

/// [term] added to [history]: trimmed, moved to the front when already
/// present (exact match), and cut to [limit]. Blank terms change nothing.
List<String> addToSearchHistory(
  List<String> history,
  String term, {
  int limit = searchHistoryLimit,
}) {
  final trimmed = term.trim();
  if (trimmed.isEmpty) return history;
  return [
    trimmed,
    for (final item in history)
      if (item != trimmed) item,
  ].take(limit).toList();
}

/// Search history of this device, newest first, persisted in preferences.
@Riverpod(keepAlive: true)
class SearchHistory extends _$SearchHistory {
  @override
  List<String> build() {
    final saved =
        ref.watch(prefsProvider).getStringList(PrefKeys.searchHistory) ??
        const <String>[];
    return [
      for (final item in saved)
        if (item.trim().isNotEmpty) item,
    ].take(searchHistoryLimit).toList();
  }

  Future<void> add(String term) async {
    final next = addToSearchHistory(state, term);
    if (next == state) return;
    state = next;
    await ref.read(prefsProvider).setStringList(PrefKeys.searchHistory, next);
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(prefsProvider).remove(PrefKeys.searchHistory);
  }
}
