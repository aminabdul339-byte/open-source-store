import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/search/data/search_image.dart';
import 'package:jiyun_app_client/features/search/data/search_product.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';

import '../../support/fakes.dart';
import '../home/home_test_support.dart';

SearchProduct fakeProduct(
  int n, {
  String channel = '1688',
  int? cents = 12345,
  String? image,
}) => SearchProduct(
  id: 'p$n',
  channel: channel,
  title: 'Running shoe $n',
  imageUrl: image,
  priceCnyCents: cents,
);

/// One page of [count] products numbered from [start].
ProductSearchPage fakePage(int start, int count, {bool hasMore = true}) =>
    ProductSearchPage(
      items: [for (var i = 0; i < count; i++) fakeProduct(start + i)],
      hasMore: hasMore,
    );

/// Answers search requests from queued completers, so a test steps a screen
/// through first load, next page, refresh and failures.
class FakeSearchRepository implements SearchRepository {
  final requests = <({SearchQuery query, int page})>[];
  final _waiting = <String, Completer<ProductSearchPage>>{};
  final uploads = <List<int>>[];
  Object? uploadError;
  String uploadId = 'tmp_up_1';
  List<int> imageBytes = const [];

  static String _key(SearchQuery q, int page) {
    final r = q.refinements;
    final filters = r.filters.toList()..sort();
    return '${q.channel.apiValue}|${q.keyword}|${q.img}|${r.sort.name}|'
        '${r.priceStart}|${r.priceEnd}|${filters.join(',')}|$page';
  }

  Completer<ProductSearchPage> _slot(SearchQuery q, int page) =>
      _waiting[_key(q, page)] ??= (Completer<ProductSearchPage>()
        // A failure staged before the request is made is not "unhandled".
        ..future.ignore());

  /// Answers the request for ([q], [page]), whether it was made yet or not.
  void complete(SearchQuery q, int page, ProductSearchPage result) =>
      _slot(q, page).complete(result);

  void fail(SearchQuery q, int page, Object error) =>
      _slot(q, page).completeError(error);

  /// Forget the answer so the next request for it waits again.
  void forget(SearchQuery q, int page) => _waiting.remove(_key(q, page));

  @override
  Future<ProductSearchPage> search(SearchQuery query, int page) {
    requests.add((query: query, page: page));
    return _slot(query, page).future;
  }

  @override
  Future<ProductSearchPage> searchKeyword(SearchQuery query, int page) =>
      search(query, page);

  @override
  Future<ProductSearchPage> searchImage(SearchQuery query, int page) =>
      search(query, page);

  @override
  Future<String> uploadSearchImage(List<int> jpegBytes) async {
    uploads.add(jpegBytes);
    final error = uploadError;
    if (error != null) throw error;
    return uploadId;
  }

  @override
  Future<List<int>> readUploadedImage(String id) async => imageBytes;
}

class FakeImagePicker implements SearchImagePicker {
  String? path = '/photos/a.jpg';
  Object? error;
  final picked = <SearchImageSource>[];

  @override
  Future<String?> pick(SearchImageSource source) async {
    picked.add(source);
    final e = error;
    if (e != null) throw e;
    return path;
  }
}

class FakeCompressor implements SearchImageCompressor {
  /// Byte count returned for successive attempts (the last one repeats);
  /// null means "could not read the image".
  List<int?> sizes = [1000];
  final calls = <({int side, int quality})>[];

  @override
  Future<Uint8List?> toJpeg(
    String path, {
    required int side,
    required int quality,
  }) async {
    calls.add((side: side, quality: quality));
    final i = calls.length - 1;
    final size = i < sizes.length ? sizes[i] : sizes.last;
    return size == null ? null : Uint8List(size);
  }
}

/// Everything a search test needs: the app starting on [route], with the
/// repository, picker, compressor and toaster replaced by fakes.
class SearchFixture {
  SearchFixture({
    this.route = '/search',
    this.token,
    FakeSearchRepository? repository,
    this.extraOverrides = const [],
  }) : repository = repository ?? FakeSearchRepository();

  final String route;
  final String? token;
  final FakeSearchRepository repository;

  /// Added after the search fakes (the product screens' fakes, for tests that
  /// open a product).
  final List<Override> extraOverrides;
  final picker = FakeImagePicker();
  final compressor = FakeCompressor();
  late final HomeFixture home;

  RecordingToaster get toaster => home.toaster;

  Future<Widget> app(WidgetTester tester) async {
    usePhoneSurface(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = route;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    home = HomeFixture(
      token: token,
      extraOverrides: <Override>[
        searchRepositoryProvider.overrideWithValue(repository),
        searchImagePickerProvider.overrideWithValue(picker),
        searchImageCompressorProvider.overrideWithValue(compressor),
        ...extraOverrides,
      ],
    );
    return home.app();
  }
}
