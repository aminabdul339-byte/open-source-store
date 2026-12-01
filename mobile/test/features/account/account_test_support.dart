import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/theme/app_theme.dart';
import 'package:jiyun_app_client/core/theme/scale.dart';
import 'package:jiyun_app_client/core/ui/toaster.dart';
import 'package:jiyun_app_client/features/account/account_page.dart';
import 'package:jiyun_app_client/features/account/change_email_page.dart';
import 'package:jiyun_app_client/features/account/change_password_page.dart';
import 'package:jiyun_app_client/features/account/delete_account_page.dart';
import 'package:jiyun_app_client/features/account/data/account_repository.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/auth/data/me_provider.dart';
import 'package:jiyun_app_client/gen/account/models/me.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';
import '../auth/auth_test_support.dart';

class MockAccountRepository extends Mock implements AccountRepository {}

Me fakeAccountMe({
  bool? hasPassword = true,
  bool emailDeliveryConfigured = true,
  String? pendingEmail,
  String name = 'Alex Chen',
  String memberCode = 'HB10293',
}) => Me.fromJson({
  'id': 'u1',
  'name': name,
  'email': 'alex.chen@example.com',
  'memberCode': memberCode,
  'phone': null,
  'country': null,
  'isAdmin': false,
  'demoMode': false,
  'preferences': null,
  'emailDeliveryConfigured': emailDeliveryConfigured,
  'googleSignIn': false,
  'hasPassword': ?hasPassword,
  if (pendingEmail != null)
    'pendingEmail': {
      'email': pendingEmail,
      'expiresAt': '2030-01-01T00:00:00.000Z',
    },
});

/// The account pages inside a small router (account -> password / email, and
/// a stand-in for the Me tab where logout lands).
class AccountHarness {
  AccountHarness({Future<Me?> Function()? me})
    : _me = me ?? (() async => fakeAccountMe());

  final Future<Me?> Function() _me;
  final account = MockAccountRepository();
  final auth = MockAuthRepository();
  final toaster = RecordingToaster();
  int meLoads = 0;

  /// Prefix of the location the router was at (for navigation asserts).
  late final GoRouter router;

  Widget app({String start = '/member-center/profile'}) {
    loadL10n('en');
    router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(
          path: '/member-center/profile',
          builder: (_, _) => const AccountPage(),
        ),
        GoRoute(
          path: '/member-center/profile/password',
          builder: (_, _) => const ChangePasswordPage(),
        ),
        GoRoute(
          path: '/member-center/profile/email',
          builder: (_, _) => const ChangeEmailPage(),
        ),
        GoRoute(
          path: '/member-center/profile/delete',
          builder: (_, _) => const DeleteAccountPage(),
        ),
        GoRoute(
          path: const HomeRoute().location,
          builder: (_, _) => const Scaffold(body: Text('HOME TAB')),
        ),
        GoRoute(
          path: const MeRoute().location,
          builder: (_, _) => const Scaffold(body: Text('ME TAB')),
        ),
      ],
    );
    final overrides = <Override>[
      meProvider.overrideWith((ref) {
        meLoads++;
        return _me();
      }),
      accountRepositoryProvider.overrideWithValue(account),
      authRepositoryProvider.overrideWithValue(auth),
      toasterProvider.overrideWithValue(toaster),
    ];
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: router,
        builder: (context, child) {
          Scale.init(context);
          return child!;
        },
      ),
    );
  }
}

/// A phone-sized surface; the account pages are short.
void phoneSurface(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder fieldWithHint(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Finder textField(int index) => find.byType(TextField).at(index);

/// A field label: it is a rich text (`* Label`), which `find.text` skips.
Finder label(String text) => find.textContaining(text, findRichText: true);
