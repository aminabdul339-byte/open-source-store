import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/currency/display_price.dart';
import '../../../core/currency/exchange_rates.dart';
import '../../../gen/shipping_estimates/models/calculator_options.dart';
import '../../../gen/shipping_estimates/models/channel.dart';
import '../../../gen/shipping_estimates/models/estimate.dart';
import '../../../gen/shipping_estimates/models/estimate_shipping_request.dart';

/// `GET /api/shipping/calculator/options`: public, so it works for guests.
final freightOptionsProvider = FutureProvider.autoDispose<CalculatorOptions>((
  ref,
) async {
  final client = ref.watch(apiProvider).shippingEstimates;
  return (await guardApi(client.calculatorOptions)).data;
}, retry: noRetry);

/// `GET /api/shipping/calculator/channel` for a line and the destination the
/// estimate was made for.
final freightChannelProvider = FutureProvider.autoDispose
    .family<Channel, ({String code, String country})>((ref, key) async {
      final client = ref.watch(apiProvider).shippingEstimates;
      final response = await guardApi(
        () => client.getChannel(code: key.code, country: key.country),
      );
      return response.data;
    }, retry: noRetry);

/// `POST /api/shipping/calculator`.
final freightEstimateProvider =
    Provider<Future<Estimate> Function(EstimateShippingRequest)>((ref) {
      final client = ref.watch(apiProvider).shippingEstimates;
      return (request) async =>
          (await guardApi(() => client.estimateShipping(body: request))).data;
    });

/// Formats a `priceUsdFen` in the customer's display currency.
final freightPriceLabelProvider = Provider<String Function(int)>((ref) {
  final display = ref.watch(displayCurrencyProvider);
  final usd = ref.watch(
    exchangeRatesProvider.select((rates) => rates.value?.byCode('USD')),
  );
  return (usdFen) => formatUsdDisplayPrice(usdFen, display: display, usd: usd);
});
