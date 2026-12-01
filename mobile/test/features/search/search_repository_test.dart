import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/search/data/search_query.dart';
import 'package:jiyun_app_client/features/search/data/search_repository.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';

Map<String, Object?> _item(
  String id, {
  Map<String, String>? title,
  List<String> images = const [
    'https://img.example/1.jpg',
    'https://img.example/2.jpg',
  ],
  int? cents = 8900,
  String channel = '1688',
}) => {
  'id': id,
  'channel': channel,
  'title':
      title ??
      {'original': '跑鞋', 'translated': 'Running shoes', 'language': 'en'},
  'sourceUrl': 'https://detail.1688.com/offer/$id.html',
  'images': images,
  'variants': <Object?>[],
  'pricing': 'preview_required',
  'price': {
    'currency': 'CNY',
    'displayOnly': true,
    'unitPriceCents': cents,
    'promotionPriceCents': null,
  },
};

Map<String, Object?> _page(
  List<Map<String, Object?>> items, {
  int page = 1,
  num? total,
}) => {
  'data': {'items': items, 'page': page, 'pageSize': 20, 'total': total},
  'requestId': 'req_1',
};

void main() {
  late FakeHttpClientAdapter adapter;
  late SearchRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = adapter;
    repository = SearchRepository(Api(dio));
  });

  Map<String, Object?> sentBody() {
    final data = adapter.last.data;
    return (data is String ? jsonDecode(data) : data) as Map<String, Object?>;
  }

  group('keyword search', () {
    test('posts only channel, keyword, paging and language', () async {
      adapter.enqueue(FakeReply.json(_page([_item('1')], total: 1)));
      await repository.searchKeyword(
        const SearchQuery(
          keyword: '  running shoes ',
          channel: SearchChannel.taobao,
          // Sort, price and filter are not part of the website's keyword search.
          refinements: SearchRefinements(
            sort: SearchSort.priceAsc,
            priceStart: '10',
            filters: {'isQqyx'},
          ),
          language: 'zh-CN',
        ),
        2,
      );
      expect(adapter.last.method, 'POST');
      expect(adapter.last.path, '/api/products/search');
      expect(sentBody(), {
        'channel': 'taobao',
        'keyword': 'running shoes',
        'page': 2,
        'page_size': 20,
        'language': 'zh-CN',
      });
    });

    test(
      'maps items: translated title, first image, CNY fen, has more',
      () async {
        adapter.enqueue(
          FakeReply.json(
            _page([
              _item('1'),
              _item('2', cents: null, images: const [], channel: ''),
            ], total: 45),
          ),
        );
        final page = await repository.searchKeyword(
          const SearchQuery(keyword: 'shoes', language: 'en'),
          1,
        );
        expect(page.items, hasLength(2));
        final first = page.items.first;
        expect(first.id, '1');
        expect(first.title, 'Running shoes');
        expect(first.imageUrl, 'https://img.example/1.jpg');
        expect(first.priceCnyCents, 8900);
        expect(first.sourceUrl, 'https://detail.1688.com/offer/1.html');
        final second = page.items.last;
        expect(second.imageUrl, isNull);
        expect(second.priceCnyCents, isNull);
        expect(second.channel, '');
        // 1 x 20 < 45
        expect(page.hasMore, isTrue);
      },
    );

    test('an unknown total keeps going while pages are full', () async {
      adapter.enqueue(
        FakeReply.json(_page([for (var i = 0; i < 20; i++) _item('$i')])),
      );
      final page = await repository.searchKeyword(
        const SearchQuery(keyword: 'shoes', language: 'en'),
        1,
      );
      expect(page.hasMore, isTrue);
    });

    test('API errors become ApiFailures', () async {
      adapter.enqueue(
        FakeReply.json({
          'error': {
            'code': 'RATE_LIMITED',
            'message': 'Too many product requests. Try again shortly.',
          },
          'requestId': 'r',
        }, status: 429),
      );
      await expectLater(
        repository.searchKeyword(
          const SearchQuery(keyword: 'shoes', language: 'en'),
          1,
        ),
        throwsA(
          isA<ServerFailure>()
              .having((e) => e.statusCode, 'status', 429)
              .having((e) => e.message, 'message', contains('Too many')),
        ),
      );
    });

    test('search() answers an empty query without a request', () async {
      final page = await repository.search(
        const SearchQuery(keyword: '  ', language: 'en'),
        1,
      );
      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
      expect(adapter.requests, isEmpty);
    });
  });

  group('image search', () {
    test(
      'an upload id goes as uploadId, nothing else about the image',
      () async {
        adapter.enqueue(FakeReply.json(_page([_item('1')], total: 1)));
        await repository.search(
          const SearchQuery(
            img: 'tmp_20261126_abc.jpg',
            channel: SearchChannel.weidian,
            refinements: SearchRefinements(sort: SearchSort.priceDesc),
            language: 'en',
          ),
          3,
        );
        expect(adapter.last.path, '/api/products/search-by-image');
        expect(sentBody(), {
          'channel': 'weidian',
          'uploadId': 'tmp_20261126_abc.jpg',
          'page': 3,
          'page_size': 20,
          'language': 'en',
        });
      },
    );

    test('an https URL goes as image_url', () async {
      adapter.enqueue(FakeReply.json(_page([_item('1')], total: 1)));
      await repository.search(
        const SearchQuery(img: 'https://img.example/a.jpg', language: 'en'),
        1,
      );
      expect(sentBody()['image_url'], 'https://img.example/a.jpg');
      expect(sentBody().containsKey('uploadId'), isFalse);
    });

    test('a signed-out request is an UnauthorizedFailure', () async {
      adapter.enqueue(
        FakeReply.json({
          'error': {'code': 'UNAUTHORIZED', 'message': 'Sign in'},
          'requestId': 'r',
        }, status: 401),
      );
      await expectLater(
        repository.search(
          const SearchQuery(img: 'tmp_x.jpg', language: 'en'),
          1,
        ),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });

  group('upload', () {
    test('multipart file + temporary=true; returns the id', () async {
      adapter.enqueue(
        FakeReply.json({
          'data': {
            'id': 'tmp_20261126_up.jpg',
            'filename': 'tmp_20261126_up.jpg',
            'url': '/api/uploads/images/tmp_20261126_up.jpg',
            'contentType': 'image/jpeg',
            'size': 3,
            'width': 1,
            'height': 1,
            'createdAt': 1,
            'temporary': true,
            'expiresAt': 2,
          },
          'requestId': 'r',
        }),
      );
      final id = await repository.uploadSearchImage([1, 2, 3]);
      expect(id, 'tmp_20261126_up.jpg');
      expect(adapter.last.path, '/api/uploads/images');
      final form = adapter.last.data as FormData;
      expect(form.files.map((e) => e.key), contains('file'));
      final file = form.files.firstWhere((e) => e.key == 'file').value;
      expect(file.contentType?.mimeType, 'image/jpeg');
      expect(file.length, 3);
      final temporary = form.files
          .firstWhere((e) => e.key == 'temporary')
          .value;
      expect(temporary.length, utf8.encode('true').length);
    });
  });
}
