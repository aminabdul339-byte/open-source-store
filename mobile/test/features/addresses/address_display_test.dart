import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/addresses/data/address_display.dart';
import 'package:jiyun_app_client/gen/addresses/models/address_response.dart';

Address$Response _address({
  String code = 'US',
  String country = 'United States',
  String state = 'NY',
  String city = 'New York',
  String postal = '10118',
}) => Address$Response(
  id: 'address-1',
  name: 'Alex Chen',
  firstName: 'Alex',
  lastName: 'Chen',
  phoneCode: '+1',
  phone: '5550142266',
  countryCode: code,
  countryName: country,
  state: state,
  city: city,
  postalCode: postal,
  addressLine1: ' 350 Fifth Avenue ',
  addressLine2: ' Apt 4B ',
  district: ' Midtown ',
  email: null,
  company: null,
  regionCode: 'east',
  isDefault: true,
);

void main() {
  test('omits blank lines and combines US city, state and postal code', () {
    expect(formatAddressLines(_address()), [
      '350 Fifth Avenue',
      'Apt 4B',
      'Midtown',
      'New York, NY 10118',
      'UNITED STATES',
    ]);
    expect(
      formatAddressLines(
        _address(
          code: ' xy ',
          country: ' ',
          city: ' London ',
          state: 'LONDON',
          postal: ' ',
        ).copyWith(addressLine2: ' ', district: null),
      ),
      ['350 Fifth Avenue', 'London', 'XY'],
    );
  });

  test('uses the postal-first, separate-lines and Brazilian formats', () {
    expect(
      formatAddressLines(
        _address(
          code: 'de',
          country: 'Germany',
          city: 'Berlin',
          state: 'Berlin',
          postal: '10115',
        ),
      ).skip(3),
      ['10115 Berlin', 'GERMANY'],
    );
    expect(
      formatAddressLines(
        _address(
          code: 'GB',
          country: 'United Kingdom',
          city: 'London',
          state: 'Greater London',
          postal: 'W1U 3BW',
        ),
      ).skip(3),
      ['London', 'Greater London', 'W1U 3BW', 'UNITED KINGDOM'],
    );
    expect(
      formatAddressLines(
        _address(
          code: 'BR',
          country: 'Brazil',
          city: 'São Paulo',
          state: 'SP',
          postal: '01000-000',
        ),
      ).skip(3),
      ['São Paulo - SP', '01000-000', 'BRAZIL'],
    );
  });

  test('builds flag emoji from two ISO letters', () {
    expect(countryFlagEmoji('US'), '🇺🇸');
    expect(countryFlagEmoji('gb'), '🇬🇧');
    expect(countryFlagEmoji('USA'), isEmpty);
    expect(countryFlagEmoji('1A'), isEmpty);
  });
}
