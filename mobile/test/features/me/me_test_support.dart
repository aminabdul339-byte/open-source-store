import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/app.dart';
import 'package:jiyun_app_client/core/l10n/locale_codes.dart';
import 'package:jiyun_app_client/core/session/session_store.dart';
import 'package:jiyun_app_client/core/ui/toaster.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/auth/data/security_config.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/gen/account/models/me.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/home_fakes.dart';
import '../../support/prefs.dart';
import '../auth/auth_test_support.dart';

Me fakeMe() => Me.fromJson({
  'id': 'u1',
  'name': 'Alex Chen',
  'email': 'alex@example.com',
  'memberCode': 'HB10293',
  'phone': null,
  'country': null,
  'isAdmin': false,
  'demoMode': false,
  'preferences': null,
  'emailDeliveryConfigured': true,
  'googleSignIn': false,
});

/// The wallet and count requests of the Me tab, answered locally. Pass a
/// loader to count requests, delay or fail them.
List<Override> meSummaryOverrides({
  Future<MeWallet?> Function()? wallet,
  Future<({int warehouseParcels, int unpaidShipments})?> Function()? nav,
  Future<int> Function()? orders,
}) => [
  meWalletProvider.overrideWith(
    (ref) =>
        wallet?.call() ??
        Future.value(const MeWallet(balanceMinor: 12840, currency: 'USD')),
  ),
  meNavCountsProvider.overrideWith(
    (ref) =>
        nav?.call() ?? Future.value((warehouseParcels: 6, unpaidShipments: 1)),
  ),
  mePurchaseOrderCountsProvider.overrideWith(
    (ref) async =>
        (awaitingPayment: orders == null ? 2 : await orders(), after: 0),
  ),
];

late SharedPreferencesWithCache _prefs;

class MeFixture {
  MeFixture({String? token}) : store = memorySessionStore(token: token);

  final MockSessionStore store;
  final repo = MockAuthRepository();
  final toaster = RecordingToaster();
  late final ProviderContainer container;

  Widget app({List<Override> extraOverrides = const []}) {
    final overrides = [
      ...homeOverrides(prefs: _prefs),
      ...meSummaryOverrides(),
      ...extraOverrides,
      sessionStoreProvider.overrideWithValue(store),
      authRepositoryProvider.overrideWithValue(repo),
      securityConfigProvider.overrideWith(
        (ref) async => const SecurityConfig(),
      ),
      toasterProvider.overrideWithValue(toaster),
    ];
    container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    return UncontrolledProviderScope(
      container: container,
      child: EasyLocalization(
        supportedLocales: [for (final c in supportedLocaleCodes) Locale(c)],
        path: 'assets/l10n',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        useOnlyLangCode: true,
        child: const App(),
      ),
    );
  }
}

/// go_router starts at the platform's default route; earlier tests move it.
///
/// The surface is tall: the Me tab is a long page whose Logout row and
/// environment line sit below the cards.
void startAtHome(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(390, 1500)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.defaultRouteNameTestValue = '/';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
}

Future<void> openMe(WidgetTester tester) async {
  await tester.tap(find.text('Me'));
  await tester.pumpAndSettle();
}

void meTestSetUp() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    _prefs = await testPrefs();
    await EasyLocalization.ensureInitialized();
    EasyLocalization.logger.enableBuildModes = [];
  });
}
