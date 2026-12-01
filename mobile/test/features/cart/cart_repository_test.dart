import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/cart/data/cart_repository.dart';
import 'package:jiyun_app_client/gen/api.dart';

import '../../support/fake_adapter.dart';
import 'cart_test_support.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late CartRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    repository = CartRepository(
      Api(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
      ),
    );
  });

  Map<String, Object?> body() {
    final data = adapter.last.data;
    return (data is String ? jsonDecode(data) : data) as Map<String, Object?>;
  }

  Map<String, Object?> envelope(Object? data) => {
    'data': data,
    'requestId': 'r',
  };

  test('GET /api/cart parses standard and manual groups', () async {
    adapter.enqueue(
      FakeReply.json(
        envelope(
          cartDataJson([
            standardGroupJson([standardItemJson('i1', quantity: 2)]),
            manualGroupJson([manualItemJson('m1')]),
          ]),
        ),
      ),
    );
    final groups = await repository.load('en');
    expect(adapter.last.path, '/api/cart');
    expect(groups, hasLength(2));
    expect(groups[0].manual, isFalse);
    expect(groups[1].manual, isTrue);
    final entry = groups[0].entries.single;
    expect(entry.id, 'i1');
    expect(entry.version, 1);
  });

  test('PATCH /api/cart/items/:id sends quantity and version', () async {
    adapter.enqueue(
      FakeReply.json(envelope(standardItemJson('i1', quantity: 5, version: 2))),
    );
    final updated = await repository.updateQuantity(
      standardEntry('i1', version: 1),
      5,
      'en',
    );
    expect(adapter.last.method, 'PATCH');
    expect(adapter.last.path, '/api/cart/items/i1');
    expect(body(), {'quantity': 5, 'version': 1});
    expect(updated.quantity, 5);
    expect(updated.version, 2);
  });

  test('DELETE /api/cart/items/:id', () async {
    adapter.enqueue(FakeReply.json(envelope({'ok': true})));
    await repository.remove(standardEntry('i1'));
    expect(adapter.last.method, 'DELETE');
    expect(adapter.last.path, '/api/cart/items/i1');
  });

  test('PUT /api/cart/manual-items/:id sends the whole form', () async {
    final entry = manualEntry('m1', version: 3, quantities: [2]);
    adapter.enqueue(
      FakeReply.json(
        envelope(manualItemJson('m1', version: 4, quantities: [6])),
      ),
    );
    final updated = await repository.updateManual(
      entry,
      entry.formWithQuantity(0, 6),
    );
    expect(adapter.last.method, 'PUT');
    expect(adapter.last.path, '/api/cart/manual-items/m1');
    final sent = body();
    expect(sent['version'], 3);
    final form = sent['form']! as Map;
    expect(form['sourcePlatform'], 'jd');
    expect(form['sellerName'], 'JD seller');
    expect(((form['items']! as List).single as Map)['quantity'], 6);
    expect(updated.version, 4);
    expect(updated.lines.single.quantity, 6);
  });

  test('DELETE /api/cart/manual-items/:id sends the version', () async {
    adapter.enqueue(FakeReply.json(envelope({'ok': true})));
    await repository.removeManual(manualEntry('m1', version: 3));
    expect(adapter.last.method, 'DELETE');
    expect(adapter.last.path, '/api/cart/manual-items/m1');
    expect(body(), {'version': 3});
  });
}
