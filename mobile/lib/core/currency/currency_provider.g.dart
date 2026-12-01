// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'currency_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Display currency chosen by the customer, or null to follow the store
/// settlement currency from `GET /api/locale`.
///
/// This is client-side only, as on the website: the API has no currency
/// header or parameter (the settlement currency is a store-wide setting) and
/// amounts always arrive in the currency the response states. The choice only
/// drives the display conversion of CNY reference prices with the rates from
/// `GET /api/exchange-rates`; it is never used to charge.

@ProviderFor(Currency)
final currencyProvider = CurrencyProvider._();

/// Display currency chosen by the customer, or null to follow the store
/// settlement currency from `GET /api/locale`.
///
/// This is client-side only, as on the website: the API has no currency
/// header or parameter (the settlement currency is a store-wide setting) and
/// amounts always arrive in the currency the response states. The choice only
/// drives the display conversion of CNY reference prices with the rates from
/// `GET /api/exchange-rates`; it is never used to charge.
final class CurrencyProvider extends $NotifierProvider<Currency, String?> {
  /// Display currency chosen by the customer, or null to follow the store
  /// settlement currency from `GET /api/locale`.
  ///
  /// This is client-side only, as on the website: the API has no currency
  /// header or parameter (the settlement currency is a store-wide setting) and
  /// amounts always arrive in the currency the response states. The choice only
  /// drives the display conversion of CNY reference prices with the rates from
  /// `GET /api/exchange-rates`; it is never used to charge.
  CurrencyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currencyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currencyHash();

  @$internal
  @override
  Currency create() => Currency();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$currencyHash() => r'fe62afbfed6f0775f1f8292b87f5221821f54d03';

/// Display currency chosen by the customer, or null to follow the store
/// settlement currency from `GET /api/locale`.
///
/// This is client-side only, as on the website: the API has no currency
/// header or parameter (the settlement currency is a store-wide setting) and
/// amounts always arrive in the currency the response states. The choice only
/// drives the display conversion of CNY reference prices with the rates from
/// `GET /api/exchange-rates`; it is never used to charge.

abstract class _$Currency extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
