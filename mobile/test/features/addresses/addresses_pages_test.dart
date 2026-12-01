import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/features/addresses/addresses_page.dart';
import 'package:jiyun_app_client/features/addresses/widgets/address_card.dart';
import 'package:jiyun_app_client/features/addresses/widgets/address_fields.dart';
import 'package:jiyun_app_client/shared/widgets/app_confirm_dialog.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';

const _addresses = '/api/addresses';
const _destinations = '/api/destinations';
const _confirmDelete = 'Are you sure you want to delete this address?';
final _addButton = find.widgetWithText(FilledButton, 'Add shipping address');

Map<String, Object?> _address({
  String id = 'address-1',
  String firstName = 'Alex',
  String lastName = 'Chen',
  bool isDefault = true,
}) => {
  'id': id,
  'name': '$firstName $lastName',
  'firstName': firstName,
  'lastName': lastName,
  'phoneCode': '+1',
  'phone': '5550142266',
  'countryCode': 'US',
  'countryName': 'United States',
  'state': 'NY',
  'city': 'New York',
  'postalCode': '10118',
  'addressLine1': '350 Fifth Avenue',
  'addressLine2': 'Apt 4B',
  'district': 'Midtown',
  'email': 'alex@example.com',
  'company': 'Example Co',
  'regionCode': 'NY',
  'isDefault': isDefault,
};

FakeReply _data(Object? data, {Duration delay = Duration.zero}) =>
    FakeReply.json({'data': data, 'requestId': 'req_test'}, delay: delay);

FakeReply _failure(String message, {Duration delay = Duration.zero}) =>
    FakeReply.json(
      {
        'error': {'code': 'TEST_ERROR', 'message': message},
        'requestId': 'req_test',
      },
      status: 422,
      delay: delay,
    );

final _catalog = _data({
  'countries': [
    {
      'code': 'CA',
      'name': 'Canada',
      'dial': '+1',
      'regions': [
        {'code': 'ON', 'name': 'Ontario'},
      ],
    },
    {
      'code': 'GB',
      'name': 'United Kingdom',
      'dial': '+44',
      'regions': [
        {'code': 'LON', 'name': 'London'},
        {'code': 'WLS', 'name': 'Wales'},
      ],
    },
    {
      'code': 'US',
      'name': 'United States',
      'dial': '+1',
      'regions': [
        {'code': 'NY', 'name': 'New York'},
        {'code': 'WA', 'name': 'Washington'},
      ],
    },
  ],
});

class _Fixture {
  final http = FakeHttpClientAdapter();
  final app = HomeFixture(token: 'stored');

  List<String> get requests => [
    for (final request in http.requests) '${request.method} ${request.path}',
  ];

  Future<void> open(WidgetTester tester, {String? location}) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue =
        location ?? const AddressesRoute().location;
    final widget = await app.app();
    app.container.read(dioProvider).httpClientAdapter = http;
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump();
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _input(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Future<void> _enter(WidgetTester tester, String hint, String value) async {
  final field = _input(hint);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

void main() {
  homeTestSetUp();

  testWidgets('shows four skeletons then a server error and retries to empty', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _failure('Addresses unavailable', delay: const Duration(seconds: 1)),
      )
      ..enqueue(_data([]));
    await f.open(tester);
    expect(find.byType(AddressCardsSkeleton), findsOneWidget);
    expect(find.byType(SkeletonBox), findsNWidgets(32));
    expect(_addButton, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text('Addresses unavailable'), findsOneWidget);
    expect(_addButton, findsNothing);

    await _tapText(tester, 'Try again');
    expect(f.requests, ['GET $_addresses', 'GET $_addresses']);
    expect(find.text('No saved addresses'), findsOneWidget);
    expect(tester.widget<FilledButton>(_addButton).onPressed, isNotNull);
    expect(
      tester.widget<EmptyState>(find.byType(EmptyState)).illustration,
      EmptyIllustration.addresses,
    );
    expect(find.text('No more'), findsNothing);
  });

  testWidgets('shows server order and formatting, then pulls to refresh', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(
        _data([
          _address(id: 'new', firstName: 'New', isDefault: false),
          _address(),
        ]),
      )
      ..enqueue(
        _data([
          _address(firstName: 'Refreshed'),
        ], delay: const Duration(seconds: 1)),
      );
    await f.open(tester);
    await tester.pumpAndSettle();
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('350 Fifth Avenue'), findsNWidgets(2));
    expect(find.text('New York, NY 10118'), findsNWidgets(2));
    expect(find.text('UNITED STATES'), findsNWidgets(2));
    expect(_addButton, findsOneWidget);
    expect(
      tester.getTopLeft(find.text('New Chen')).dy,
      lessThan(tester.getTopLeft(find.text('Alex Chen')).dy),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 350));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(f.requests, ['GET $_addresses', 'GET $_addresses']);
    expect(find.text('Refreshed Chen'), findsNothing);
    expect(tester.widget<FilledButton>(_addButton).onPressed, isNotNull);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(f.requests, ['GET $_addresses', 'GET $_addresses']);
    expect(find.text('Refreshed Chen'), findsOneWidget);
    expect(find.text('Alex Chen'), findsNothing);
  });

  testWidgets(
    'confirm Delete calls the API, toasts and refreshes the default',
    (tester) async {
      final f = _Fixture();
      f.http
        ..enqueue(
          _data([
            _address(),
            _address(id: 'second', firstName: 'Mia', isDefault: false),
          ]),
        )
        ..enqueue(_data({'ok': true}, delay: const Duration(seconds: 1)))
        ..enqueue(_data([_address(id: 'second', firstName: 'Mia')]));
      await f.open(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(find.text(_confirmDelete), findsOneWidget);
      expect(f.requests, ['GET $_addresses']);

      await tester.tap(
        find.descendant(
          of: find.byType(AppConfirmDialog),
          matching: find.text('Delete'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.widget<FilledButton>(_addButton).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(f.requests, [
        'GET $_addresses',
        'DELETE $_addresses/address-1',
        'GET $_addresses',
      ]);
      expect(f.app.toaster.messages, ['success: Address deleted successfully']);
      expect(find.text('Alex Chen'), findsNothing);
      expect(find.text('Mia Chen'), findsOneWidget);
      expect(find.text('Default'), findsOneWidget);
      expect(tester.widget<FilledButton>(_addButton).onPressed, isNotNull);
    },
  );

  testWidgets('cancel Delete keeps the address without a write', (
    tester,
  ) async {
    final f = _Fixture();
    f.http.enqueue(_data([_address()]));
    await f.open(tester);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Delete');
    await _tapText(tester, 'Cancel');
    expect(f.requests, ['GET $_addresses']);
    expect(f.app.toaster.messages, isEmpty);
    expect(find.text('Alex Chen'), findsOneWidget);
  });

  testWidgets('the form has a full-width save button and closes via Back', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(_data([]))
      ..enqueue(_catalog);
    await f.open(tester);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Add shipping address');

    final footer = find.byType(AddressFormFooter);
    expect(
      find.descendant(of: footer, matching: find.text('Cancel')),
      findsNothing,
    );
    final save = find.descendant(
      of: footer,
      matching: find.widgetWithText(FilledButton, 'Confirm'),
    );
    final footerBounds = tester.getRect(footer);
    final buttonBounds = tester.getRect(save);
    expect(buttonBounds.left - footerBounds.left, 16);
    expect(footerBounds.right - buttonBounds.right, 16);
    expect(buttonBounds.height, 48);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(AddressesPage), findsOneWidget);
    expect(footer, findsNothing);
    expect(f.requests, ['GET $_addresses', 'GET $_destinations']);
  });

  testWidgets(
    'add uses searchable destinations and sends the website payload',
    (tester) async {
      final f = _Fixture();
      f.http
        ..enqueue(_data([]))
        ..enqueue(_catalog)
        ..enqueue(_data(_address()))
        ..enqueue(_data([_address()]));
      await f.open(tester);
      await tester.pumpAndSettle();
      await _tapText(tester, 'Add shipping address');
      expect(find.text('Add New Address'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(_input('Please enter your first name'))
            .maxLength,
        40,
      );
      expect(
        tester
            .widget<TextField>(_input('Please enter your last name'))
            .maxLength,
        40,
      );
      expect(
        tester
            .widget<TextField>(
              _input('Apartment, suite, unit, floor (optional)'),
            )
            .maxLength,
        160,
      );
      await _enter(tester, 'Please enter your first name', ' Alex ');
      await _enter(tester, 'Please enter your last name', ' Chen ');
      await _tapText(tester, 'Country');
      expect(find.text('Country / Region'), findsOneWidget);
      expect(find.text('🇬🇧'), findsOneWidget);
      await _enter(tester, 'Search country', 'nothing');
      expect(find.text('No results'), findsOneWidget);
      await _enter(tester, 'Search country', 'KINGDOM');
      expect(find.text('Canada'), findsNothing);
      await _tapText(tester, 'United Kingdom');

      await _enter(tester, 'Province/State', ' London ');
      await _enter(tester, 'City', ' London ');
      await _enter(tester, 'Please enter your address', ' 12 Baker Street ');
      await _enter(
        tester,
        'Apartment, suite, unit, floor (optional)',
        ' Flat 4 ',
      );
      await _enter(tester, 'Please enter your postal code', ' NW1 ');
      await _tapText(tester, '+44');
      expect(find.text('+1'), findsOneWidget);
      await _tapText(tester, '+1');
      await _enter(tester, 'Please enter your contact number', ' 5550142266 ');
      await _tapText(tester, 'Confirm');

      expect(f.requests, [
        'GET $_addresses',
        'GET $_destinations',
        'POST $_addresses',
        'GET $_addresses',
      ]);
      expect(f.http.requests[2].data, {
        'firstName': 'Alex',
        'lastName': 'Chen',
        'phoneCode': '+1',
        'phone': ' 5550142266 ',
        'countryCode': 'GB',
        'regionCode': 'LON',
        'state': 'London',
        'city': ' London ',
        'postalCode': ' NW1 ',
        'addressLine1': ' 12 Baker Street ',
        'addressLine2': 'Flat 4',
        'isDefault': true,
      });
      expect(f.app.toaster.messages, ['success: Address added successfully']);
      expect(find.text('Shipping Address'), findsOneWidget);
      expect(find.text('Alex Chen'), findsOneWidget);
    },
  );

  testWidgets(
    'edit prefills, sends PATCH with preserved fields and refreshes',
    (tester) async {
      final f = _Fixture();
      f.http
        ..enqueue(_data([_address(isDefault: false)]))
        ..enqueue(_catalog)
        ..enqueue(_data(_address(firstName: 'Mia')))
        ..enqueue(_data([_address(firstName: 'Mia')]));
      await f.open(tester);
      await tester.pumpAndSettle();
      await _tapText(tester, 'Edit');
      expect(find.text('Edit Address'), findsOneWidget);
      expect(find.text('United States'), findsOneWidget);
      expect(find.text('Alex'), findsOneWidget);
      expect(find.text('Apt 4B'), findsOneWidget);
      await _enter(tester, 'Please enter your first name', 'Mia');
      final formScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('+1'),
        250,
        scrollable: formScroll,
      );
      expect(find.text('+1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Set as default address'),
        200,
        scrollable: formScroll,
      );
      await _tapText(tester, 'Set as default address');
      await _tapText(tester, 'Save Changes');

      expect(f.requests, [
        'GET $_addresses',
        'GET $_destinations',
        'PATCH $_addresses/address-1',
        'GET $_addresses',
      ]);
      expect(f.http.requests[2].data, {
        'firstName': 'Mia',
        'lastName': 'Chen',
        'phoneCode': '+1',
        'phone': '5550142266',
        'countryCode': 'US',
        'regionCode': 'NY',
        'state': 'NY',
        'city': 'New York',
        'postalCode': '10118',
        'addressLine1': '350 Fifth Avenue',
        'addressLine2': 'Apt 4B',
        'district': 'Midtown',
        'email': 'alex@example.com',
        'company': 'Example Co',
        'isDefault': true,
      });
      expect(f.app.toaster.messages, ['success: Address updated successfully']);
      expect(find.text('Mia Chen'), findsOneWidget);
      expect(find.text('Default'), findsOneWidget);
    },
  );

  testWidgets(
    'submits to the server once while busy and keeps the form on error',
    (tester) async {
      final f = _Fixture();
      f.http
        ..enqueue(_data([]))
        ..enqueue(_catalog)
        ..enqueue(
          _failure('Enter a first name.', delay: const Duration(seconds: 1)),
        );
      await f.open(tester);
      await tester.pumpAndSettle();
      await _tapText(tester, 'Add shipping address');
      final confirm = find.text('Confirm');
      await tester.tap(confirm);
      await tester.tap(confirm);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Saving…'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(f.requests, [
        'GET $_addresses',
        'GET $_destinations',
        'POST $_addresses',
      ]);
      expect(f.app.toaster.messages, ['error: Enter a first name.']);
      expect(find.text('Add New Address'), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
    },
  );

  testWidgets('opens an edit deep link from the list API', (tester) async {
    final f = _Fixture();
    f.http
      ..enqueue(_data([_address()]))
      ..enqueue(_catalog);
    await f.open(
      tester,
      location: const AddressFormRoute(id: 'address-1').location,
    );
    await tester.pumpAndSettle();
    expect(f.requests, ['GET $_addresses', 'GET $_destinations']);
    expect(find.text('Edit Address'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
  });

  testWidgets('reloads once when the cached list is missing the edit id', (
    tester,
  ) async {
    final f = _Fixture();
    f.http
      ..enqueue(_data([]))
      ..enqueue(_data([_address()]))
      ..enqueue(_catalog);
    await f.open(tester);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(AddressesPage));
    unawaited(const AddressFormRoute(id: 'address-1').push<void>(context));
    await tester.pumpAndSettle();
    expect(f.requests, [
      'GET $_addresses',
      'GET $_addresses',
      'GET $_destinations',
    ]);
    expect(find.text('Edit Address'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets('missing edit address toasts and returns to the list', (
    tester,
  ) async {
    final f = _Fixture();
    f.http.enqueue(_data([]));
    await f.open(
      tester,
      location: const AddressFormRoute(id: 'missing').location,
    );
    await tester.pumpAndSettle();
    expect(f.requests, ['GET $_addresses']);
    expect(f.app.toaster.messages, ['error: Address not found.']);
    expect(find.text('Shipping Address'), findsOneWidget);
  });
}
