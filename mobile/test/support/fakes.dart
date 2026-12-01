import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/core/ui/toaster.dart';
import 'package:mocktail/mocktail.dart';

class MockSessionStore extends Mock implements SessionStore {}

/// A [SessionStore] mock backed by a variable, so reads reflect writes.
MockSessionStore memorySessionStore({String? token}) {
  final store = MockSessionStore();
  var current = token;
  when(store.read).thenAnswer((_) async => current);
  when(() => store.write(any())).thenAnswer((invocation) async {
    current = invocation.positionalArguments.first as String;
  });
  when(store.clear).thenAnswer((_) async {
    current = null;
  });
  when(() => store.readProfile(any())).thenAnswer((_) async => null);
  when(() => store.writeProfile(any(), any())).thenAnswer((_) async {});
  when(() => store.readWallet(any())).thenAnswer((_) async => null);
  when(() => store.writeWallet(any(), any())).thenAnswer((_) async {});
  return store;
}

/// A [Toaster] that records messages as `success: …` / `error: …` / `info: …`.
class RecordingToaster implements Toaster {
  final List<String> messages = [];

  @override
  void success(String message) => messages.add('success: $message');

  @override
  void error(String message) => messages.add('error: $message');

  @override
  void info(String message) => messages.add('info: $message');
}
