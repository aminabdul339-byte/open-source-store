// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exchange_rates.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loaded once and kept; a failure is retried explicitly (`ref.invalidate`).

@ProviderFor(exchangeRates)
final exchangeRatesProvider = ExchangeRatesProvider._();

/// Loaded once and kept; a failure is retried explicitly (`ref.invalidate`).

final class ExchangeRatesProvider
    extends
        $FunctionalProvider<
          AsyncValue<ExchangeRates>,
          ExchangeRates,
          FutureOr<ExchangeRates>
        >
    with $FutureModifier<ExchangeRates>, $FutureProvider<ExchangeRates> {
  /// Loaded once and kept; a failure is retried explicitly (`ref.invalidate`).
  ExchangeRatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'exchangeRatesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exchangeRatesHash();

  @$internal
  @override
  $FutureProviderElement<ExchangeRates> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ExchangeRates> create(Ref ref) {
    return exchangeRates(ref);
  }
}

String _$exchangeRatesHash() => r'6401533d02ac80d3fd070c66e9cffe2fee338898';

/// The currency prices are displayed in: the saved choice resolved against the
/// enabled rates; null until the rates load (or when there are none).

@ProviderFor(displayCurrency)
final displayCurrencyProvider = DisplayCurrencyProvider._();

/// The currency prices are displayed in: the saved choice resolved against the
/// enabled rates; null until the rates load (or when there are none).

final class DisplayCurrencyProvider
    extends $FunctionalProvider<CurrencyRate?, CurrencyRate?, CurrencyRate?>
    with $Provider<CurrencyRate?> {
  /// The currency prices are displayed in: the saved choice resolved against the
  /// enabled rates; null until the rates load (or when there are none).
  DisplayCurrencyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'displayCurrencyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$displayCurrencyHash();

  @$internal
  @override
  $ProviderElement<CurrencyRate?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CurrencyRate? create(Ref ref) {
    return displayCurrency(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CurrencyRate? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CurrencyRate?>(value),
    );
  }
}

String _$displayCurrencyHash() => r'75b9fe435b67efee501a21a8697c2a9174619d95';
