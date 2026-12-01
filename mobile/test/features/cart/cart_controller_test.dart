import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/features/cart/data/cart_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/prefs.dart';
import 'cart_test_support.dart';

Future<ProviderContainer> _container(FakeCartRepository repository) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(
    overrides: [
      ...cartOverrides(repository),
      prefsProvider.overrideWithValue(await testPrefs()),
      sessionStoreProvider.overrideWithValue(memorySessionStore(token: 't')),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.notifier).ready;
  await container.read(cartControllerProvider.future);
  return container;
}

void main() {
  test('clampQuantity: at least 1, at most stock and 999', () {
    expect(CartController.clampQuantity(0), 1);
    expect(CartController.clampQuantity(-5), 1);
    expect(CartController.clampQuantity(5, stock: 3), 3);
    expect(CartController.clampQuantity(5000), 999);
    expect(CartController.clampQuantity(500, stock: 2000), 500);
  });

  test('a signed-out cart is empty and asks nothing', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = FakeCartRepository([]);
    final container = ProviderContainer(
      overrides: [
        ...cartOverrides(repo),
        prefsProvider.overrideWithValue(await testPrefs()),
        sessionStoreProvider.overrideWithValue(memorySessionStore()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionProvider.notifier).ready;
    final snapshot = await container.read(cartControllerProvider.future);
    expect(snapshot.shops, isEmpty);
    expect(repo.loads, 0);
  });

  test(
    'setQuantity applies the response and the next write uses its version',
    () async {
      final repo = FakeCartRepository([
        standardGroup([standardEntry('a', version: 1)]),
      ]);
      final container = await _container(repo);
      final controller = container.read(cartControllerProvider.notifier);
      expect(await controller.setQuantity('a', 4), 4);
      expect(await controller.setQuantity('a', 5), 5);
      expect(repo.calls, ['patch a q=4 v=1', 'patch a q=5 v=2']);
      // Same quantity: nothing is sent.
      expect(await controller.setQuantity('a', 5), isNull);
      expect(repo.calls, hasLength(2));
    },
  );

  test('a failed write throws the failure and keeps the cart', () async {
    final repo = FakeCartRepository([
      standardGroup([standardEntry('a')]),
    ])..writeError = const NetworkFailure();
    final container = await _container(repo);
    await expectLater(
      container.read(cartControllerProvider.notifier).setQuantity('a', 2),
      throwsA(isA<NetworkFailure>()),
    );
    final snapshot = container.read(cartControllerProvider).value!;
    expect(snapshot.shops.single.lines.single.quantity, 1);
  });

  group('remove', () {
    test(
      'deleting some lines of a manual entry updates it, all deletes it',
      () async {
        final repo = FakeCartRepository([
          manualGroup([
            manualEntry('m1', quantities: [1, 2, 3]),
          ]),
        ]);
        final container = await _container(repo);
        final controller = container.read(cartControllerProvider.notifier);
        var result = await controller.remove(['m1:0', 'm1:2']);
        expect(result.failure, isNull);
        expect(result.removedIds, ['m1:0', 'm1:2']);
        // One PUT with only the kept line, at the entry's version.
        expect(repo.calls, ['put m1 q=2 v=3']);
        final line = container
            .read(cartControllerProvider)
            .value!
            .shops
            .single
            .lines
            .single;
        expect(line.id, 'm1');

        result = await controller.remove(['m1']);
        expect(repo.calls.last, 'delete-manual m1 v=4');
        expect(container.read(cartControllerProvider).value!.shops, isEmpty);
      },
    );

    test('stops at the first failure and reports what was removed', () async {
      final repo = FakeCartRepository([
        standardGroup([
          standardEntry('a'),
          standardEntry('b'),
          standardEntry('c'),
        ]),
      ])..failDeletes.add('b');
      final container = await _container(repo);
      final result = await container
          .read(cartControllerProvider.notifier)
          .remove(['a', 'b', 'c']);
      expect(result.removedIds, ['a']);
      expect(result.failure, isA<NetworkFailure>());
      // 'c' was never tried; 'b' and 'c' are still in the cart.
      expect(repo.calls, ['delete a', 'delete b']);
      expect(
        container
            .read(cartControllerProvider)
            .value!
            .shops
            .single
            .lines
            .map((line) => line.id),
        ['b', 'c'],
      );
    });
  });
}
