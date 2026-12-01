import 'package:flutter/painting.dart' show Size;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/ui/in_app_browser.dart';
import 'package:jiyun_app_client/features/addresses/data/addresses.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/shipments/data/shipment_models.dart';
import 'package:jiyun_app_client/features/shipments/data/shipments_repository.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_data.dart';
import 'package:jiyun_app_client/gen/addresses/models/address_response.dart';
import 'package:jiyun_app_client/gen/addresses/models/destination.dart';
import 'package:jiyun_app_client/gen/payments/models/payment_options.dart';

import '../home/home_test_support.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Address$Response testAddress({
  String id = 'address-1',
  String name = 'Emily Carter',
  bool isDefault = true,
  String phone = '5550142288',
  String city = 'Austin',
  String line1 = '1250 Maple Avenue',
}) => Address$Response.fromJson({
  'id': id,
  'name': name,
  'firstName': name.split(' ').first,
  'lastName': name.split(' ').last,
  'phoneCode': '+1',
  'phone': phone,
  'countryCode': 'US',
  'countryName': 'United States',
  'state': 'TX',
  'city': city,
  'postalCode': '78701',
  'addressLine1': line1,
  'addressLine2': 'Apt 4B',
  'district': null,
  'email': null,
  'company': null,
  'regionCode': null,
  'isDefault': isDefault,
});

final defaultAddress = testAddress();
final secondAddress = testAddress(
  id: 'address-2',
  name: 'Liam Novak',
  isDefault: false,
  phone: '7700900123',
  city: 'Bristol',
  line1: '22 Harbour Road',
);

const parcelOne = ShipmentParcel(
  id: 'pkg-1',
  number: 'SF1423987650123',
  eligible: true,
  weightGrams: 850,
  lengthMm: 320,
  widthMm: 200,
  heightMm: 120,
  goods: [ParcelGoods(name: "Men's casual sneakers", quantity: 1)],
  attributes: ['General Cargo'],
);

const parcelTwo = ShipmentParcel(
  id: 'pkg-2',
  number: 'YT8812340056712',
  eligible: true,
  weightGrams: 420,
  lengthMm: 220,
  widthMm: 160,
  heightMm: 90,
  goods: [
    ParcelGoods(name: 'Wireless over-ear headphones', quantity: 1),
    ParcelGoods(name: 'Zip pouch organizer', quantity: 2),
  ],
  attributes: ['Battery', 'Magnetic'],
);

const routeDhl = QuoteRoute(
  code: 'DHL',
  name: 'DHL Express (Air)',
  currency: 'USD',
  minFen: 4860,
  maxFen: 5240,
  daysMin: 5,
  daysMax: 8,
);
const routeEms = QuoteRoute(
  code: 'EMS',
  name: 'EMS Economy',
  currency: 'USD',
  minFen: 3120,
  maxFen: 3120,
  daysMin: 12,
  daysMax: 20,
);
const routeSea = QuoteRoute(
  code: 'SEA',
  name: 'Sea-Air Saver',
  currency: 'USD',
  minFen: 2280,
  maxFen: 2510,
);

final testQuote = ShippingQuote(
  quoteId: 'quote-1',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
  routes: const [routeDhl, routeEms, routeSea],
);

ShipmentCheckout testCheckout({
  String id = 'checkout-1',
  String status = 'READY',
  int total = 4860,
  int balance = 3000,
  DateTime? expiresAt,
  List<({String id, String label})> items = const [
    (id: 'shipment-1', label: 'SHP-20261122-0087'),
  ],
}) => ShipmentCheckout(
  id: id,
  status: status,
  currency: 'USD',
  totalFen: total,
  walletBalanceFen: balance,
  amountNeededFen: total > balance ? total - balance : 0,
  expiresAt: expiresAt ?? DateTime.now().add(const Duration(hours: 1)),
  items: items,
);

class CreatedShipmentCall {
  CreatedShipmentCall({
    required this.addressId,
    required this.packageIds,
    required this.quoteId,
    required this.routeCode,
    required this.key,
  });

  final String addressId;
  final List<String> packageIds;
  final String quoteId;
  final String routeCode;
  final String key;
}

/// Answers every shipping call locally and records what was asked.
class FakeShipmentsRepository implements ShipmentsRepository {
  final Map<String, ShipmentParcel?> parcels = {
    'pkg-1': parcelOne,
    'pkg-2': parcelTwo,
  };
  Future<ShipmentParcel?> Function(String id)? parcelLoader;
  Future<ShippingQuote> Function(List<String> ids, String addressId)? quoter;
  Future<String> Function(CreatedShipmentCall call)? creator;
  Future<ShipmentDetailView> Function()? shipmentLoader;
  Future<List<TrackingEvent>> Function()? trackingLoader;
  Future<ShipmentCheckout> Function()? checkoutCreator;
  Future<ShipmentCheckout> Function()? checkoutLoader;
  Future<ShipmentCheckout> Function(String key)? payer;
  Future<String?> Function()? stripeStarter;
  bool stripeAvailable = true;

  final quotes = <({List<String> ids, String addressId})>[];
  final created = <CreatedShipmentCall>[];
  final checkoutReads = <String>[];
  final checkoutCreations = <String>[];
  final walletPayments = <({String id, String key})>[];
  final stripeStarts = <String>[];
  int optionReads = 0;
  int shipmentReads = 0;
  int trackingReads = 0;

  @override
  Future<ShipmentParcel?> parcel(String id) async {
    if (parcelLoader != null) return parcelLoader!(id);
    return parcels[id];
  }

  @override
  Future<ShippingQuote> quote(List<String> packageIds, String addressId) async {
    quotes.add((ids: packageIds, addressId: addressId));
    return quoter == null ? testQuote : await quoter!(packageIds, addressId);
  }

  @override
  Future<String> createShipment({
    required String addressId,
    required List<String> packageIds,
    required String quoteId,
    required String routeCode,
    required String key,
  }) async {
    final call = CreatedShipmentCall(
      addressId: addressId,
      packageIds: packageIds,
      quoteId: quoteId,
      routeCode: routeCode,
      key: key,
    );
    created.add(call);
    return creator == null ? 'shipment-new' : await creator!(call);
  }

  @override
  Future<ShipmentDetailView> shipment(String id) async {
    shipmentReads++;
    return shipmentLoader == null ? testShipment() : await shipmentLoader!();
  }

  @override
  Future<List<TrackingEvent>> tracking(String id) async {
    trackingReads++;
    return trackingLoader == null ? const [] : await trackingLoader!();
  }

  @override
  Future<ShipmentCheckout> createCheckout(String shipmentId) async {
    checkoutCreations.add(shipmentId);
    return checkoutCreator == null ? testCheckout() : await checkoutCreator!();
  }

  @override
  Future<ShipmentCheckout> checkout(String id) async {
    checkoutReads.add(id);
    return checkoutLoader == null ? testCheckout() : await checkoutLoader!();
  }

  @override
  Future<ShipmentCheckout> payCheckout(String id, String key) async {
    walletPayments.add((id: id, key: key));
    return payer == null
        ? testCheckout(status: 'PAID', balance: 0)
        : await payer!(key);
  }

  @override
  Future<String?> startStripe(String id) async {
    stripeStarts.add(id);
    return stripeStarter == null
        ? 'https://checkout.stripe.com/c/pay/session-example'
        : await stripeStarter!();
  }

  @override
  Future<bool> stripeEnabled() async {
    optionReads++;
    return stripeAvailable;
  }
}

ShipmentDetailView testShipment({
  String status = 'TO_PAY',
  String? tracking,
  List<ShipmentBox> boxes = const [],
  int? weight = 3520,
  List<ShipmentDetailParcel>? parcels,
}) => ShipmentDetailView(
  id: 'shipment-1',
  number: 'SHP-20261122-0087',
  status: status,
  createdAt: DateTime.utc(2026, 11, 22, 15, 40, 31),
  totalFen: 9245,
  currency: 'USD',
  trackingNumber: tracking,
  methodName: 'Sea-Air Saver',
  weightGrams: weight,
  lengthMm: 450,
  widthMm: 350,
  heightMm: 280,
  destination: const ShipmentDestination(
    name: 'Emily Carter',
    phone: '1 5550142288',
    lines: ['1250 Maple Avenue', 'Apt 4B', 'Austin, TX 78701', 'UNITED STATES'],
  ),
  parcels:
      parcels ??
      const [
        ShipmentDetailParcel(
          number: 'SF1423987650123',
          weightGrams: 850,
          lengthMm: 320,
          widthMm: 200,
          heightMm: 120,
          attributes: ['General Cargo'],
          goods: [
            ParcelGoods(
              name: "Men's casual sneakers",
              quantity: 1,
              spec: 'EU 42 · White',
            ),
          ],
        ),
        ShipmentDetailParcel(
          number: 'YT8812340056712',
          weightGrams: 420,
          lengthMm: 220,
          widthMm: 160,
          heightMm: 90,
          goods: [
            ParcelGoods(name: 'Wireless over-ear headphones', quantity: 1),
            ParcelGoods(name: 'Zip pouch organizer', quantity: 2),
          ],
        ),
      ],
  boxes: boxes,
);

/// The app at [location] with the shipping repository, the addresses and the
/// payment options answered locally.
class ShipmentsFixture {
  ShipmentsFixture(
    this.repository, {
    this.addresses = const [],
    this.location = '/',
    this.balance = 3000,
    this.addressLoader,
  });

  final FakeShipmentsRepository repository;
  final List<Address$Response> addresses;
  final String location;
  final int balance;
  Future<List<Address$Response>> Function()? addressLoader;

  final browserUrls = <Uri>[];
  int walletReads = 0;
  int navReads = 0;
  int addressReads = 0;
  late final HomeFixture fixture;

  Future<void> open(WidgetTester tester) async {
    startAtHome(tester);
    // Taller than the canvas, so a lazy list builds every section.
    tester.view.physicalSize = const Size(390, 1800);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    fixture = HomeFixture(
      token: 'token',
      extraOverrides: <Override>[
        shipmentsRepositoryProvider.overrideWithValue(repository),
        addressesProvider.overrideWith((ref) async {
          addressReads++;
          return addressLoader == null ? addresses : await addressLoader!();
        }),
        addressDestinationsProvider.overrideWith(
          (ref) async => const <Destination>[],
        ),
        topUpOptionsProvider.overrideWith(
          (ref) async => const PaymentOptions(
            currency: 'USD',
            stripe: true,
            publishableKey: null,
            cardTopup: true,
            bank: false,
            bankAccounts: [],
            bankDetails: null,
            minTopupFen: 100,
            maxTopupFen: 100000,
          ),
        ),
        paymentBrowserProvider.overrideWithValue(
          (url) async => browserUrls.add(url),
        ),
        meWalletProvider.overrideWith((ref) async {
          walletReads++;
          return MeWallet(balanceMinor: balance, currency: 'USD');
        }),
        meNavCountsProvider.overrideWith((ref) async {
          navReads++;
          return (warehouseParcels: 0, unpaidShipments: 0);
        }),
      ],
    );
    await tester.pumpWidget(await fixture.app());
    await settle(tester);
  }
}
