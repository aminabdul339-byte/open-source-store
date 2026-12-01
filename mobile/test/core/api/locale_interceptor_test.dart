import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/interceptors.dart';
import 'package:jiyun_app_client/core/l10n/locale_codes.dart';

import '../../support/fake_adapter.dart';

void main() {
  Future<String?> sentLanguage(String Function() locale) async {
    final adapter = FakeHttpClientAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(LocaleInterceptor(locale));
    await dio.get<Object?>('/api/x');
    return adapter.last.headers['Accept-Language'] as String?;
  }

  test('zh is sent as cn', () async {
    expect(await sentLanguage(() => apiCodeFor(const Locale('zh'))), 'cn');
  });

  test('other locales keep their code and follow changes', () async {
    var current = 'ja';
    expect(await sentLanguage(() => current), 'ja');
    current = 'ar';
    expect(await sentLanguage(() => current), 'ar');
  });
}
