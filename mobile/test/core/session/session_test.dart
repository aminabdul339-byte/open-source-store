import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fakes.dart';

ProviderContainer _container(MockSessionStore store) {
  final container = ProviderContainer(
    overrides: [sessionStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('starts loading, then restores the stored token', () async {
    final container = _container(memorySessionStore(token: 'tok'));

    expect(container.read(sessionProvider), isA<SessionLoading>());
    await container.read(sessionProvider.notifier).ready;

    final state = container.read(sessionProvider);
    expect(state, isA<SignedIn>());
    expect((state as SignedIn).token, 'tok');
  });

  test('no stored token means signed out', () async {
    final container = _container(memorySessionStore());
    await container.read(sessionProvider.notifier).ready;
    expect(container.read(sessionProvider), isA<SignedOut>());
  });

  test('an unreadable keystore means signed out', () async {
    final store = MockSessionStore();
    when(store.read).thenThrow(Exception('keystore'));
    final container = _container(store);
    await container.read(sessionProvider.notifier).ready;
    expect(container.read(sessionProvider), isA<SignedOut>());
  });

  test('signIn stores the token, signOut clears it', () async {
    final store = memorySessionStore();
    final container = _container(store);
    final session = container.read(sessionProvider.notifier);
    await session.ready;

    await session.signIn('abc');
    expect(await session.currentToken(), 'abc');
    verify(() => store.write('abc')).called(1);

    await session.signOut();
    expect(container.read(sessionProvider), isA<SignedOut>());
    expect(await session.currentToken(), isNull);
    verify(store.clear).called(1);
  });

  test('currentToken waits for the startup load', () async {
    final container = _container(memorySessionStore(token: 'early'));
    expect(
      await container.read(sessionProvider.notifier).currentToken(),
      'early',
    );
  });

  test('the router listenable fires on session changes', () async {
    final container = _container(memorySessionStore(token: 't'));
    final listenable = container.read(sessionListenableProvider);
    var notified = 0;
    listenable.addListener(() => notified++);

    await container.read(sessionProvider.notifier).ready;
    expect(notified, 1);
    await container.read(sessionProvider.notifier).signOut();
    expect(notified, 2);
  });
}
