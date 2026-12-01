import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../gen/addresses/models/address_response.dart';
import '../../../gen/addresses/models/destination.dart';

final addressesProvider = FutureProvider.autoDispose<List<Address$Response>>((
  ref,
) async {
  final client = ref.watch(apiProvider).addresses;
  return (await guardApi(client.listAddresses)).data;
}, retry: noRetry);

final addressDestinationsProvider =
    FutureProvider.autoDispose<List<Destination>>((ref) async {
      final client = ref.watch(apiProvider).addresses;
      final response = await guardApi(client.listDestinations);
      // Keep the API order and the first entry for each country, as on the site.
      final seen = <String>{};
      return [
        for (final country in response.data.countries)
          if (country.code.isNotEmpty &&
              country.name.isNotEmpty &&
              seen.add(country.code))
            country,
      ];
    }, retry: noRetry);
