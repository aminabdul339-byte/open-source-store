import 'dart:convert';
import 'dart:io';

// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:jiyun_app_client/core/theme/app_theme.dart';
import 'package:jiyun_app_client/core/theme/scale.dart';

Map<String, dynamic> _readL10n(String code) =>
    jsonDecode(File('assets/l10n/$code.json').readAsStringSync())
        as Map<String, dynamic>;

/// Makes `'…'.tr()` resolve against the app's real `assets/l10n/<code>.json`
/// without the EasyLocalization widget.
void loadL10n(String code) {
  Localization.load(
    Locale(code),
    translations: Translations(_readL10n(code)),
    fallbackTranslations: Translations(_readL10n('en')),
  );
}

/// A MaterialApp for widget tests: app theme, [locale] strings, width-based
/// [Scale], optional text scale and reduced motion.
Widget testApp(
  Widget child, {
  String locale = 'en',
  double textScale = 1,
  bool disableAnimations = false,
}) {
  loadL10n(locale);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    locale: Locale(locale),
    supportedLocales: [Locale(locale)],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, app) {
      Scale.init(context);
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: app!,
      );
    },
    home: child,
  );
}
