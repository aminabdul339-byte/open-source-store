import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/env.dart';
import '../../gen/api.dart';
import '../l10n/locale_provider.dart';
import '../session/session_provider.dart';
import 'interceptors.dart';

part 'dio_provider.g.dart';

@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.watch(appEnvironmentProvider).apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: {Headers.acceptHeader: Headers.jsonContentType},
    ),
  );
  final session = ref.read(sessionProvider.notifier);
  dio.interceptors.addAll([
    DebugLogInterceptor(),
    LocaleInterceptor(() => ref.read(apiLocaleCodeProvider)),
    AuthInterceptor(
      readToken: session.currentToken,
      saveToken: session.signIn,
      onUnauthorized: (sent) async {
        // Ignore a late 401 from a request made with a previous session.
        if (sent != null && sent == await session.currentToken()) {
          await session.signOut();
        }
      },
    ),
    ApiErrorInterceptor(),
  ]);
  return dio;
}

/// Generated API facade (`api.cart`, `api.wallet`, ...). Wrap calls in
/// `guardApi` to get `ApiFailure`s.
@Riverpod(keepAlive: true)
Api api(Ref ref) => Api(ref.watch(dioProvider));
