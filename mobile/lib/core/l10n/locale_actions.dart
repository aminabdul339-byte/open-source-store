import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'locale_provider.dart';

extension AppLocaleActions on WidgetRef {
  /// Changes the app language: updates [localeProvider] (persisted, read by
  /// the API client) and easy_localization (needs a [BuildContext]).
  Future<void> changeAppLocale(BuildContext context, Locale locale) async {
    await read(localeProvider.notifier).set(locale);
    if (context.mounted) await context.setLocale(locale);
  }
}
