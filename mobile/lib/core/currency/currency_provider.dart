import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../prefs/prefs.dart';

part 'currency_provider.g.dart';

final _currencyCode = RegExp(r'^[A-Z]{3}$');

/// Display currency chosen by the customer, or null to follow the store
/// settlement currency from `GET /api/locale`.
///
/// This is client-side only, as on the website: the API has no currency
/// header or parameter (the settlement currency is a store-wide setting) and
/// amounts always arrive in the currency the response states. The choice only
/// drives the display conversion of CNY reference prices with the rates from
/// `GET /api/exchange-rates`; it is never used to charge.
@Riverpod(keepAlive: true)
class Currency extends _$Currency {
  @override
  String? build() {
    final saved = ref.watch(prefsProvider).getString(PrefKeys.currency);
    return saved != null && _currencyCode.hasMatch(saved) ? saved : null;
  }

  Future<void> set(String? code) async {
    if (code != null && !_currencyCode.hasMatch(code)) {
      throw ArgumentError.value(code, 'code', 'Expected an ISO 4217 code');
    }
    state = code;
    final prefs = ref.read(prefsProvider);
    if (code == null) {
      await prefs.remove(PrefKeys.currency);
    } else {
      await prefs.setString(PrefKeys.currency, code);
    }
  }
}
