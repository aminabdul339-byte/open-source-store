import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/features/addresses/address_form_page.dart';
import 'package:jiyun_app_client/features/addresses/data/addresses.dart';
import 'package:jiyun_app_client/features/forwarding/forwarding_page.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/shipments/data/shipment_models.dart';
import 'package:jiyun_app_client/features/shipments/new_shipment_page.dart';
import 'package:jiyun_app_client/features/shipments/widgets/address_section.dart';
import 'package:jiyun_app_client/features/shipments/widgets/address_select_sheet.dart';
import 'package:jiyun_app_client/features/shipments/widgets/parcel_widgets.dart';
import 'package:jiyun_app_client/features/shipments/widgets/shipping_type_section.dart';
import 'package:jiyun_app_client/gen/addresses/models/address_response.dart';
import 'package:jiyun_app_client/shared/widgets/app_network_image.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/test_app.dart';
import '../home/home_test_support.dart';
import 'shipments_test_support.dart';

String _location([String ids = 'pkg-1,pkg-2']) =>
    NewShipmentRoute(ids: ids).location;

Future<ShipmentsFixture> _open(
  WidgetTester tester, {
  FakeShipmentsRepository? repository,
  String ids = 'pkg-1,pkg-2',
  List<Address$Response>? addresses,
}) async {
  final f = ShipmentsFixture(
    repository ?? FakeShipmentsRepository(),
    addresses: addresses ?? [defaultAddress, secondAddress],
    location: _location(ids),
  );
  await f.open(tester);
  return f;
}

Finder get _submit => find.text('Submit');

Finder get _parcelsCard => find.ancestor(
  of: find.text('Parcels'),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).color == AppColors.background,
  ),
);

Finder _inParcelsCard(Finder child) =>
    find.descendant(of: _parcelsCard, matching: child);

Future<void> _tapSubmit(WidgetTester tester) async {
  await tester.tap(_submit);
  await settle(tester);
}

void main() {
  homeTestSetUp();

  testWidgets(
    'shows the default address, the parcels and the first quoted route',
    (tester) async {
      final repository = FakeShipmentsRepository();
      final f = await _open(tester, repository: repository);
      expect(find.byType(NewShipmentPage), findsOneWidget);
      expect(find.text('Combine packages'), findsOneWidget);
      expect(find.text('Emily Carter'), findsOneWidget);
      expect(find.text('Default'), findsNothing);
      expect(find.textContaining('1250 Maple Avenue, Apt 4B'), findsOneWidget);
      expect(find.text('+1 5550142288'), findsOneWidget);

      expect(_parcelsCard, findsOneWidget);
      for (final label in [
        '2',
        'Total weight:',
        '1.270 KG',
        'SF1423987650123',
        'YT8812340056712',
        '0.850 KG',
        '0.420 KG',
        'General Cargo',
        'Battery',
        'Magnetic',
      ]) {
        expect(_inParcelsCard(find.text(label)), findsOneWidget);
      }
      expect(_inParcelsCard(find.byType(Divider)), findsOneWidget);
      expect(_inParcelsCard(find.byType(ParcelNumber)), findsNothing);
      expect(_inParcelsCard(find.byType(AppNetworkImage)), findsNothing);
      expect(_inParcelsCard(find.byType(ParcelGoodsList)), findsNothing);
      expect(find.text('x2'), findsNothing);
      expect(find.textContaining('32.00*20.00*12.00 CM'), findsNothing);
      expect(
        tester.getTopRight(find.text('1.270 KG')).dx,
        tester.getTopRight(_parcelsCard).dx - 16,
      );

      expect(repository.quotes, hasLength(1));
      expect(repository.quotes.single.ids, ['pkg-1', 'pkg-2']);
      expect(repository.quotes.single.addressId, 'address-1');
      expect(find.text('Shipping Type'), findsOneWidget);
      expect(find.text('DHL Express (Air)'), findsOneWidget);
      expect(
        find.textContaining('USD 48.60–52.40', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('5–8 days'), findsOneWidget);
      expect(find.byType(RouteChoiceRow), findsNWidgets(3));
      expect(
        tester.getTopRight(find.text('USD 31.20')).dx,
        tester.getTopRight(find.text('Estimated fee')).dx,
      );
      expect(
        tester
            .widgetList<RouteChoiceRow>(find.byType(RouteChoiceRow))
            .map((row) => (row.route.code, row.selected)),
        [('DHL', true), ('EMS', false), ('SEA', false)],
      );
      expect(find.textContaining('View all'), findsNothing);
      expect(f.fixture.toaster.messages, isEmpty);
    },
  );

  for (final pendingAddresses in [true, false]) {
    testWidgets(
      'first-load skeleton hides routes and Submit (pending addresses: $pendingAddresses)',
      (tester) async {
        final addresses = Completer<List<Address$Response>>();
        final parcels = Completer<ShipmentParcel?>();
        final repository = FakeShipmentsRepository();
        if (!pendingAddresses) repository.parcelLoader = (_) => parcels.future;
        final fixture = ShipmentsFixture(
          repository,
          location: _location('pkg-1'),
          addresses: [defaultAddress],
          addressLoader: pendingAddresses ? () => addresses.future : null,
        );
        await fixture.open(tester);

        Finder bonesOfWidth(double width) => find.byWidgetPredicate(
          (widget) => widget is SkeletonBox && widget.width == width,
        );
        expect(bonesOfWidth(36), findsOneWidget);
        expect(bonesOfWidth(64), findsOneWidget);
        expect(bonesOfWidth(118), findsOneWidget);
        expect(bonesOfWidth(150), findsNWidgets(3));
        expect(bonesOfWidth(78), findsNWidgets(3));
        expect(bonesOfWidth(56), findsNWidgets(3));
        expect(find.text('Shipping Type'), findsNothing);
        expect(_submit, findsNothing);
        expect(repository.quotes, isEmpty);

        if (pendingAddresses) {
          addresses.complete([defaultAddress]);
        } else {
          parcels.complete(parcelOne);
        }
        await settle(tester);
        expect(find.text('SF1423987650123'), findsOneWidget);
        expect(find.text('Shipping Type'), findsOneWidget);
        expect(_submit, findsOneWidget);
      },
    );
  }

  testWidgets('quoting shows a skeleton and Submit stays disabled', (
    tester,
  ) async {
    final pending = Completer<ShippingQuote>();
    final repository = FakeShipmentsRepository()
      ..quoter = (_, _) => pending.future;
    await _open(tester, repository: repository);
    expect(find.byType(SkeletonBox), findsNWidgets(12));
    expect(find.text('Estimated fee'), findsOneWidget);
    expect(find.text('DHL Express (Air)'), findsNothing);
    await _tapSubmit(tester);
    expect(repository.created, isEmpty);

    pending.complete(testQuote);
    await settle(tester);
    expect(find.text('DHL Express (Air)'), findsOneWidget);
  });

  testWidgets('no-route reasons are inline, silent, and disable Submit', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository()
      ..quoter = (_, _) async => const ShippingQuote(
        routes: [],
        failureMessage: 'Battery cargo is not allowed on any route',
      );
    final f = await _open(tester, repository: repository);
    expect(find.text('No suitable route found'), findsOneWidget);
    expect(
      find.text('Battery cargo is not allowed on any route'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
    await _tapSubmit(tester);
    expect(repository.created, isEmpty);
    expect(f.fixture.toaster.messages, isEmpty);
  });

  testWidgets('API failure shows its message inline and retries this address', (
    tester,
  ) async {
    final pending = Completer<ShippingQuote>();
    var attempt = 0;
    final repository = FakeShipmentsRepository()
      ..quoter = (_, _) async {
        if (attempt++ == 0) {
          throw const ServerFailure(
            statusCode: 422,
            code: 'QUOTE_FAILED',
            serverMessage: 'Could not get a quote for this country',
          );
        }
        return pending.future;
      };
    final f = await _open(tester, repository: repository);
    expect(f.fixture.toaster.messages, isEmpty);
    expect(find.text('Could not get a quote for this country'), findsOneWidget);
    await _tapSubmit(tester);
    expect(repository.created, isEmpty);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Try again'));
    await tester.pump();
    expect(repository.quotes.map((quote) => quote.addressId), [
      'address-1',
      'address-1',
    ]);
    expect(find.byType(SkeletonBox), findsNWidgets(12));
    pending.complete(testQuote);
    await settle(tester);
    expect(find.text('Try again'), findsNothing);
    expect(find.byType(RouteChoiceRow), findsNWidgets(3));
  });

  testWidgets('no routes and no reason shows fallback copy without an action', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository()
      ..quoter = (_, _) async => const ShippingQuote(routes: []);
    final f = await _open(tester, repository: repository);
    expect(f.fixture.toaster.messages, isEmpty);
    expect(find.text('No suitable route found'), findsOneWidget);
    expect(
      find.text(
        'None of our routes ship these parcels to this address. Try another address, or contact support.',
      ),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets(
    'all five quoted routes stay inline in server order and the fifth is selectable',
    (tester) async {
      final repository = FakeShipmentsRepository()
        ..quoter = (_, _) async => ShippingQuote(
          quoteId: testQuote.quoteId,
          expiresAt: testQuote.expiresAt,
          routes: const [
            routeDhl,
            routeEms,
            routeSea,
            QuoteRoute(
              code: 'AIR',
              name: 'Air Economy',
              currency: 'USD',
              minFen: 3000,
              maxFen: 3000,
            ),
            QuoteRoute(
              code: 'GROUND',
              name: 'Ground Saver',
              currency: 'USD',
              minFen: 1800,
              maxFen: 2200,
            ),
          ],
        );
      await _open(tester, repository: repository);
      final rows = find.byType(RouteChoiceRow);
      expect(rows, findsNWidgets(5));
      expect(find.textContaining('View all'), findsNothing);

      const codes = ['DHL', 'EMS', 'SEA', 'AIR', 'GROUND'];
      Iterable<(String, bool)> selection() => tester
          .widgetList<RouteChoiceRow>(rows)
          .map((row) => (row.route.code, row.selected));
      expect(selection(), [for (final code in codes) (code, code == 'DHL')]);
      expect(
        tester.getTopLeft(find.text('Ground Saver')).dy,
        greaterThan(tester.getTopLeft(find.text('Air Economy')).dy),
      );
      await tester.tap(find.text('Ground Saver'));
      await tester.pump();
      expect(selection(), [for (final code in codes) (code, code == 'GROUND')]);

      await _tapSubmit(tester);
      expect(repository.created.single.routeCode, 'GROUND');
      expect(repository.created.single.quoteId, 'quote-1');
    },
  );

  testWidgets(
    'Submit sends the quote, one idempotency key and goes to the list',
    (tester) async {
      final pending = Completer<String>();
      final repository = FakeShipmentsRepository()
        ..creator = (_) => pending.future;
      final f = await _open(tester, repository: repository);
      final container = f.fixture.container;
      final navSub = container.listen(meNavCountsProvider, (_, _) {});
      addTearDown(navSub.close);
      await settle(tester);
      final reads = f.navReads;

      final submit = tester.getCenter(_submit);
      await tester.tapAt(submit);
      await tester.pump();
      await tester.tapAt(submit);
      await settle(tester);
      expect(repository.created, hasLength(1));
      final call = repository.created.single;
      expect(call.addressId, 'address-1');
      expect(call.packageIds, ['pkg-1', 'pkg-2']);
      expect(call.quoteId, 'quote-1');
      expect(call.routeCode, 'DHL');
      expect(call.key, isNotEmpty);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      pending.complete('shipment-new');
      await settle(tester);
      expect(f.fixture.toaster.messages, ['success: Created successfully']);
      expect(find.byType(NewShipmentPage), findsNothing);
      expect(find.byType(ForwardingPage), findsOneWidget);
      expect(f.navReads, greaterThan(reads));

      // Back does not return into the submitted form.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(NewShipmentPage), findsNothing);
    },
  );

  testWidgets(
    'a lost response retries with the same key; a new choice gets a new one',
    (tester) async {
      var attempt = 0;
      final repository = FakeShipmentsRepository()
        ..creator = (_) async {
          attempt++;
          if (attempt == 1) throw const TimeoutFailure();
          if (attempt == 2) {
            throw const ServerFailure(
              statusCode: 422,
              code: 'REJECTED',
              serverMessage: 'Parcel is already in a shipment',
            );
          }
          return 'shipment-new';
        };
      final f = await _open(tester, repository: repository);
      await _tapSubmit(tester);
      expect(f.fixture.toaster.messages.last, startsWith('error: '));
      expect(find.byType(NewShipmentPage), findsOneWidget);

      await _tapSubmit(tester);
      expect(
        f.fixture.toaster.messages.last,
        'error: Parcel is already in a shipment',
      );
      expect(repository.created[1].key, repository.created[0].key);

      // Another route is another request: a new key.
      await tester.tap(find.text('Sea-Air Saver'));
      await settle(tester);
      await _tapSubmit(tester);
      expect(repository.created[2].routeCode, 'SEA');
      expect(repository.created[2].key, isNot(repository.created[0].key));
      expect(find.byType(ForwardingPage), findsOneWidget);
    },
  );

  testWidgets('an expired quote asks again instead of submitting', (
    tester,
  ) async {
    var calls = 0;
    final repository = FakeShipmentsRepository()
      ..quoter = (_, _) async {
        calls++;
        return ShippingQuote(
          quoteId: 'quote-$calls',
          expiresAt: calls == 1
              ? DateTime.now().subtract(const Duration(seconds: 1))
              : DateTime.now().add(const Duration(hours: 1)),
          routes: const [routeDhl],
        );
      };
    final f = await _open(tester, repository: repository);
    await _tapSubmit(tester);
    expect(f.fixture.toaster.messages, ['error: Checkout expired']);
    expect(repository.created, isEmpty);
    expect(repository.quotes, hasLength(2));

    await _tapSubmit(tester);
    expect(repository.created.single.quoteId, 'quote-2');
  });

  testWidgets('the address sheet picks another address and quotes again', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    await _open(tester, repository: repository);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    await tester.tap(find.textContaining('1250 Maple Avenue'));
    await settle(tester);
    expect(find.text('Shipping address'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('Liam Novak'), findsOneWidget);
    expect(find.text('Confirm'), findsNothing);

    await tester.tap(find.text('Liam Novak'));
    await settle(tester);
    expect(find.text('Shipping address'), findsNothing);
    expect(find.text('Liam Novak'), findsOneWidget);
    expect(find.text('Emily Carter'), findsNothing);
    expect(repository.quotes.last.addressId, 'address-2');
    expect(repository.quotes, hasLength(2));

    await _tapSubmit(tester);
    expect(repository.created.single.addressId, 'address-2');
  });

  testWidgets('Arabic mirrors placements and keeps phone and price LTR', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ShippingAddressSection(
                  address: defaultAddress,
                  onChange: () {},
                  onAdd: () {},
                  onEdit: () {},
                ),
                RouteChoiceRow(route: routeDhl, selected: true, onTap: () {}),
              ],
            ),
          ),
        ),
        locale: 'ar',
      ),
    );

    final name = find.text('Emily Carter');
    final phone = find.text('+1 5550142288');
    final route = find.text('DHL Express (Air)');
    final price = find.text('USD 48.60–52.40');
    expect(tester.getCenter(phone).dx, lessThan(tester.getCenter(name).dx));
    expect(tester.getCenter(price).dx, lessThan(tester.getCenter(route).dx));
    expect(tester.getTopLeft(price).dx, 16);
    expect(tester.widget<Text>(phone).textDirection, TextDirection.ltr);
    expect(tester.widget<Text>(price).textDirection, TextDirection.ltr);
    expect(find.textContaining('\u20665–8\u2069'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sheet Add and Edit actions open the address form', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    final f = await _open(tester, repository: repository);
    await tester.tap(find.text('Emily Carter'));
    await settle(tester);
    await tester.tap(find.text('Add new address'));
    await settle(tester);
    expect(
      tester.widget<AddressFormPage>(find.byType(AddressFormPage)).addressId,
      isNull,
    );
    final reads = f.addressReads;
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(NewShipmentPage), findsOneWidget);
    expect(f.addressReads, greaterThan(reads));
    expect(repository.quotes, hasLength(2));

    await tester.tap(find.text('Emily Carter'));
    await settle(tester);
    await tester.tap(find.byTooltip('Edit Address').last);
    await settle(tester);
    expect(
      tester.widget<AddressFormPage>(find.byType(AddressFormPage)).addressId,
      'address-2',
    );
  });

  testWidgets('the incomplete banner edits the selected address directly', (
    tester,
  ) async {
    await _open(
      tester,
      addresses: [
        testAddress(city: ''),
        secondAddress,
      ],
    );
    expect(
      find.text(
        'Please complete the shipping address to avoid delays in shipment.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Emily Carter'));
    await settle(tester);
    expect(find.text('Incomplete'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    await tester.tap(find.text('Edit'));
    await settle(tester);
    expect(find.text('Shipping address'), findsNothing);
    expect(
      tester.widget<AddressFormPage>(find.byType(AddressFormPage)).addressId,
      'address-1',
    );
  });

  testWidgets('without a saved address the card opens the form directly', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    await _open(tester, repository: repository, addresses: []);
    expect(find.text('Add shipping address'), findsOneWidget);
    expect(
      find.text('Shipping options appear once an address is set'),
      findsOneWidget,
    );
    expect(repository.quotes, isEmpty);
    expect(find.text('Shipping Type'), findsNothing);
    await tester.tap(find.text('Add shipping address'));
    await settle(tester);
    expect(find.text('Shipping address'), findsNothing);
    expect(
      tester.widget<AddressFormPage>(find.byType(AddressFormPage)).addressId,
      isNull,
    );
  });

  testWidgets('the empty address sheet still offers Add new address', (
    tester,
  ) async {
    AddressSheetResult? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [addressesProvider.overrideWith((ref) async => [])],
        child: testApp(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => result = await showAddressSelectSheet(
                  context,
                  selectedId: null,
                ),
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open sheet'));
    await settle(tester);
    expect(find.text('No saved addresses'), findsOneWidget);
    expect(
      find.text("Add a shipping address and we'll use it for this shipment."),
      findsOneWidget,
    );
    await tester.tap(find.text('Add new address'));
    await settle(tester);
    expect(find.text('Shipping address'), findsNothing);
    expect(result, isA<AddressAddRequested>());
  });

  testWidgets('no package IDs shows No parcel data and no quote', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository();
    await _open(tester, repository: repository, ids: '');
    expect(_inParcelsCard(find.text('No parcel data')), findsOneWidget);
    expect(find.text('No suitable route found'), findsOneWidget);
    expect(find.text('Total weight:'), findsNothing);
    expect(repository.quotes, isEmpty);
    await _tapSubmit(tester);
    expect(repository.created, isEmpty);
  });

  testWidgets('a parcel that cannot be found is dropped; an error retries', (
    tester,
  ) async {
    final repository = FakeShipmentsRepository()..parcels['pkg-2'] = null;
    await _open(tester, repository: repository);
    expect(find.text('SF1423987650123'), findsOneWidget);
    expect(find.text('YT8812340056712'), findsNothing);
    expect(repository.quotes.single.ids, ['pkg-1']);
  });

  testWidgets('a parcel read failure shows retry', (tester) async {
    final repository = FakeShipmentsRepository()
      ..parcelLoader = (_) async => throw const NetworkFailure();
    await _open(tester, repository: repository);
    expect(_inParcelsCard(find.byType(ErrorState)), findsOneWidget);
    repository.parcelLoader = null;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('SF1423987650123'), findsOneWidget);
    expect(repository.quotes, hasLength(1));
  });

  testWidgets('an ineligible parcel is not quoted', (tester) async {
    final repository = FakeShipmentsRepository()
      ..parcels['pkg-2'] = const ShipmentParcel(
        id: 'pkg-2',
        number: 'YT8812340056712',
        eligible: false,
      );
    await _open(tester, repository: repository);
    expect(repository.quotes, isEmpty);
    expect(find.text('No suitable route found'), findsOneWidget);
    expect(find.text('Total weight:'), findsNothing);
    expect(_inParcelsCard(find.text('—')), findsOneWidget);
    expect(_inParcelsCard(find.byType(ParcelAttributes)), findsOneWidget);
    await _tapSubmit(tester);
    expect(repository.created, isEmpty);
  });
}
