import '../../../gen/addresses/models/address_response.dart';

const _postalBeforeCity = {
  'DE',
  'AT',
  'CH',
  'FR',
  'BE',
  'NL',
  'LU',
  'IT',
  'ES',
  'PT',
  'PL',
  'CZ',
  'SK',
  'HU',
  'SE',
  'NO',
  'DK',
  'FI',
  'IS',
  'GR',
  'RO',
  'BG',
  'HR',
  'SI',
  'EE',
  'LV',
  'LT',
  'TR',
  'IL',
  'MX',
  'AR',
  'CL',
  'CO',
  'PE',
  'UY',
  'EC',
  'VE',
  'CR',
  'PA',
  'GT',
  'DO',
  'RU',
  'UA',
};

const _separateCityStatePostal = {
  'GB',
  'IE',
  'ZA',
  'NG',
  'KE',
  'EG',
  'IN',
  'SG',
  'MY',
  'PK',
  'BD',
  'LK',
  'GH',
  'TZ',
  'UG',
};

/// Port of the storefront's address-format.ts. Unlisted countries use the
/// same city/state/postal line as the US.
List<String> formatAddressLines(Address$Response address) {
  final code = address.countryCode.trim().toUpperCase();
  final country = address.countryName.trim();
  final city = address.city.trim();
  final state = address.state.trim();
  final postal = address.postalCode.trim();
  final String separateState = city == state ? '' : state;
  final locality = switch (code) {
    'BR' => [
      _join([city, state], ' - '),
      postal,
    ],
    _ when _postalBeforeCity.contains(code) => [
      _join([postal, city], ' '),
      separateState,
    ],
    _ when _separateCityStatePostal.contains(code) => [
      city,
      separateState,
      postal,
    ],
    _ => [
      _join([
        _join([
          city,
          if (city.toLowerCase() != state.toLowerCase()) state,
        ], ', '),
        postal,
      ], ' '),
    ],
  };
  return [
    address.addressLine1.trim(),
    address.addressLine2?.trim() ?? '',
    address.district?.trim() ?? '',
    ...locality,
    country.isEmpty ? code : country.toUpperCase(),
  ].where((line) => line.isNotEmpty).toList();
}

String _join(List<String> parts, String separator) =>
    parts.where((part) => part.isNotEmpty).join(separator);

String countryFlagEmoji(String code) {
  final iso = code.toUpperCase();
  if (!RegExp(r'^[A-Z]{2}$').hasMatch(iso)) return '';
  return String.fromCharCodes(iso.codeUnits.map((unit) => unit + 127397));
}
