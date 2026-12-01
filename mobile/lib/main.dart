import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/env.dart';
import 'app/restart.dart';
import 'core/l10n/locale_codes.dart';
import 'core/l10n/locale_provider.dart';
import 'core/prefs/prefs.dart';
import 'core/ui/app_toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  AppToast.configure();
  final prefs = await openPrefs();
  // Throws (fails the launch) on a bad ENV or a non-https release target.
  resolveEnvironment(savedName: prefs.getString(PrefKeys.environment));
  runApp(RestartHost(notify: AppToast.info, builder: (_) => buildApp(prefs)));
}

/// The whole app tree. Called again on every restart (environment switch), so
/// the environment is re-resolved from prefs each time.
Widget buildApp(SharedPreferencesWithCache prefs) {
  final startLocale = resolveInitialLocale(
    prefs.getString(PrefKeys.locale),
    PlatformDispatcher.instance.locale,
  );
  return ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      appEnvironmentProvider.overrideWithValue(
        resolveEnvironment(savedName: prefs.getString(PrefKeys.environment)),
      ),
    ],
    child: EasyLocalization(
      supportedLocales: [for (final c in supportedLocaleCodes) Locale(c)],
      path: 'assets/l10n',
      fallbackLocale: const Locale('en'),
      startLocale: startLocale,
      // localeProvider (prefs) is the source of truth, not easy_localization.
      saveLocale: false,
      child: const App(),
    ),
  );
}
