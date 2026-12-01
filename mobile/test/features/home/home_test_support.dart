import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/app.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:jiyun_app_client/app/env.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/l10n/locale_codes.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/core/theme/app_theme.dart';
import 'package:jiyun_app_client/core/theme/scale.dart';
import 'package:jiyun_app_client/core/ui/in_app_browser.dart';
import 'package:jiyun_app_client/core/ui/toaster.dart';
import 'package:jiyun_app_client/features/cart/cart_badge_provider.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/home_fakes.dart';
import '../../support/prefs.dart';
import '../../support/test_app.dart';

const testSiteOrigin = 'https://shop.example';

/// The whole app (router, tabs, easy_localization) starting on Home, with
/// every network provider Home reads answered locally.
class HomeFixture {
  HomeFixture({
    String? token,
    SessionStore? sessionStore,
    this.unread = 0,
    this.unreadLoader,
    this.cartCount = 0,
    this.cartCountLoader,
    this.categories,
    this.rates,
    this.locale = 'en',
    this.siteOrigin = testSiteOrigin,
    this.extraOverrides = const [],
  }) : store = sessionStore ?? memorySessionStore(token: token);

  final SessionStore store;
  final int unread;

  /// Replaces [unread] when a test counts or changes the answer.
  final Future<int> Function()? unreadLoader;

  /// What `GET /api/cart/count` answers (the cart badge).
  final int cartCount;

  /// Replaces [cartCount] when a test changes the answer.
  final Future<int> Function()? cartCountLoader;
  final Future<List<ProductCategory>> Function()? categories;
  final Future<ExchangeRates> Function()? rates;
  final String locale;

  /// Origin of the site and the API.
  final String siteOrigin;

  /// Added after the defaults, so a feature test can replace a provider.
  final List<Override> extraOverrides;

  /// Toasts shown, as `success: …` / `error: …` / `info: …`.
  final toaster = RecordingToaster();

  /// URLs opened in the in-app browser.
  final opened = <Uri>[];

  /// Preferences, as the app would persist them.
  late final SharedPreferencesWithCache prefs;
  int categoryRequests = 0;
  late final ProviderContainer container;

  /// The real router and tabs without the EasyLocalization widget (strings
  /// come from `assets/l10n` through [loadL10n]). Use this for everything
  /// except changing the language: a second EasyLocalization boot in the same
  /// test file does not finish loading.
  Future<Widget> app() async {
    await _init();
    loadL10n(locale);
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: container.read(routerProvider),
        locale: Locale(locale),
        supportedLocales: [Locale(locale)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) {
          Scale.init(context);
          return child!;
        },
      ),
    );
  }

  /// The whole app including easy_localization: one per test file.
  Future<Widget> localizedApp() async {
    await _init();
    return UncontrolledProviderScope(
      container: container,
      child: EasyLocalization(
        supportedLocales: [for (final c in supportedLocaleCodes) Locale(c)],
        path: 'assets/l10n',
        fallbackLocale: const Locale('en'),
        startLocale: Locale(locale),
        useOnlyLangCode: true,
        child: const App(),
      ),
    );
  }

  Future<void> _init() async {
    prefs = await testPrefs({'locale': locale});
    container = ProviderContainer(
      overrides: <Override>[
        ...homeOverrides(
          prefs: prefs,
          unread: unread,
          unreadLoader: unreadLoader,
          categories: () {
            categoryRequests++;
            return categories?.call() ?? Future.value(fakeCategories());
          },
          rates: rates,
        ),
        appEnvironmentProvider.overrideWithValue(
          AppEnvironment(
            name: 'test',
            apiBaseUrl: 'http://api.test',
            siteOrigin: siteOrigin,
          ),
        ),
        cartItemCountProvider.overrideWith(
          (ref) => cartCountLoader?.call() ?? Future.value(cartCount),
        ),
        sessionStoreProvider.overrideWithValue(store),
        toasterProvider.overrideWithValue(toaster),
        inAppBrowserProvider.overrideWithValue((url) async => opened.add(url)),
        ...extraOverrides,
      ],
    );
    addTearDown(container.dispose);
  }
}

void homeTestSetUp() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    await EasyLocalization.ensureInitialized();
    EasyLocalization.logger.enableBuildModes = [];
  });
}

/// go_router starts at the platform's default route; earlier tests move it.
void startAtHome(WidgetTester tester) {
  usePhoneSurface(tester);
  tester.platformDispatcher.defaultRouteNameTestValue = '/';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
}

/// A 390 x 844 phone (the canvas size), so the whole first screen is on it.
void usePhoneSurface(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
