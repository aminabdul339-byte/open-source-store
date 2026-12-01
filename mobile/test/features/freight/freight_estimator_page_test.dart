import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show AsyncValueExtensions;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/currency/exchange_rates.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/features/freight/data/freight_repository.dart';
import 'package:jiyun_app_client/features/freight/freight_estimator_page.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';

const _options = '/api/shipping/calculator/options';
const _estimate = '/api/shipping/calculator';
const _channel = '/api/shipping/calculator/channel';
const _serviceDescription = 'Adds padding.\nProtects fragile items.';

FakeReply _data(Object? data, {Duration delay = Duration.zero}) =>
    FakeReply.json({'data': data, 'requestId': 'req_test'}, delay: delay);

FakeReply _failure(
  String message, {
  int status = 500,
  String code = 'INTERNAL',
  Duration delay = Duration.zero,
}) => FakeReply.json(
  {
    'error': {'code': code, 'message': message},
    'requestId': 'req_test',
  },
  status: status,
  delay: delay,
);

FakeReply _optionsReply({
  bool connected = true,
  String? message,
  Duration delay = Duration.zero,
  List<Map<String, String>> attributes = const [
    {'code': 'general', 'name': 'General Cargo'},
    {'code': 'battery', 'name': 'With Battery'},
  ],
}) => _data({
  'connected': connected,
  'countries': connected
      ? [
          {'code': 'US', 'name': 'United States'},
          {'code': 'GB', 'name': 'United Kingdom'},
          {'code': 'CA', 'name': 'Canada'},
        ]
      : [],
  'attributes': connected ? attributes : [],
  'message': message,
}, delay: delay);

Map<String, Object?> _quote(
  String code,
  String name,
  int usdFen, {
  String? eta = '10–15 days',
  String? note,
  bool partial = false,
  int cny = 23160,
}) => {
  'code': code,
  'name': name,
  'description': null,
  'eta': eta,
  'note': note,
  'partial': partial,
  'priceUsdFen': usdFen,
  'referencePrice': {
    'currency': 'CNY',
    'amountCents': cny,
    'displayOnly': true,
  },
};

FakeReply _estimateReply({
  List<Map<String, Object?>>? quotes,
  Duration delay = Duration.zero,
}) => _data({
  'quotes':
      quotes ??
      [
        _quote('economy', 'US Economy Air', 3240),
        _quote('express', 'US Express (DHL)', 5890, eta: '4–7 days'),
        _quote(
          'sensitive',
          'US Sensitive Line',
          4120,
          eta: null,
          note: 'Remote areas may be charged extra after weighing.',
          partial: true,
        ),
      ],
  'disclaimer': 'Estimates only. Final freight is set after weighing.',
}, delay: delay);

Map<String, Object?> _channelData({
  String? description = 'Consolidated air freight with tracking.',
  String? range,
  List<String> delivery = const [],
  List<Map<String, Object?>>? regions,
  String? volumetric = 'Volumetric weight applies, divisor 6000',
  List<String>? restrictions,
  List<Map<String, Object?>>? services,
}) => {
  'code': 'economy',
  'name': 'US Economy Air',
  'description': description,
  'range': range,
  'volumetric': volumetric,
  'delivery': delivery,
  'regions':
      regions ??
      [
        {'code': 'US', 'name': 'Mainland US', 'eta': '10–15 days'},
        {'code': 'AK', 'name': 'Alaska & Hawaii', 'eta': '+3–5 days'},
      ],
  'restrictions':
      restrictions ??
      ['No pure batteries or power banks.', 'No branded replicas.'],
  'services':
      services ??
      [
        {
          'name': 'Extra packing',
          'mode': 'optional',
          'description': _serviceDescription,
          'price': 'CNY 10.00',
        },
      ],
  'rates': null,
  'ratePricing': {
    'priceType': 'selling',
    'currency': 'CNY',
    'fixedChargePerShipmentCents': 0,
    'referenceOnly': true,
    'note': 'Reference only.',
  },
};

class _Fixture {
  _Fixture({List<Override> overrides = const []})
    : app = HomeFixture(extraOverrides: overrides);

  final http = FakeHttpClientAdapter();
  final HomeFixture app;

  List<String> get requests => [
    for (final request in http.requests) '${request.method} ${request.path}',
  ];

  List<String> get toasts => app.toaster.messages;

  Future<void> open(WidgetTester tester) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue =
        const FreightEstimatorRoute().location;
    final widget = await app.app();
    app.container.read(dioProvider).httpClientAdapter = http;
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump();
  }

  /// Opens with the default options and settles on the form.
  Future<void> openReady(WidgetTester tester) async {
    http.enqueue(_optionsReply());
    await open(tester);
    await tester.pumpAndSettle();
  }
}

Finder _input(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Future<void> _enter(WidgetTester tester, String hint, String value) async {
  final field = _input(hint);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _pickCountry(WidgetTester tester, String name) async {
  await tester.tap(find.bySemanticsLabel('Select destination country'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// A valid form: US, General Cargo, 2.5 kg, no size.
Future<void> _fill(WidgetTester tester) async {
  await _pickCountry(tester, 'United States');
  await _tapText(tester, 'General Cargo');
  await _enter(tester, 'Enter weight', '2.5');
}

Finder get _estimateButton => find.bySemanticsLabel('Search');

Future<void> _estimateTap(WidgetTester tester) async {
  await tester.tap(_estimateButton);
  await tester.pump();
  await tester.pump();
}

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

void main() {
  homeTestSetUp();

  group('options', () {
    testWidgets('guests can fill the form while the product types load', (
      tester,
    ) async {
      final f = _Fixture();
      f.http.enqueue(_optionsReply(delay: const Duration(seconds: 1)));
      await f.open(tester);
      expect(find.text('Shipping Estimation'), findsOneWidget);
      expect(find.text('Select destination'), findsOneWidget);
      expect(find.text('Optional · all three or none'), findsOneWidget);
      expect(
        find.text('Large, light parcels may be charged by volume weight.'),
        findsOneWidget,
      );
      final placeholders = find.byType(SkeletonBox);
      expect(placeholders, findsNWidgets(3));
      expect(tester.getSize(placeholders.first).height, 36);
      expect(
        tester.getTopLeft(placeholders.at(0)).dy,
        tester.getTopLeft(placeholders.at(1)).dy,
      );
      expect(
        tester.getTopLeft(placeholders.at(2)).dy,
        greaterThan(tester.getTopLeft(placeholders.first).dy),
      );
      expect(find.text('General Cargo'), findsNothing);
      expect(
        tester.getSemantics(_estimateButton),
        matchesSemantics(
          label: 'Search',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      await tester.tap(find.text('Select destination'));
      await tester.pump();
      expect(_input('Search by country name'), findsNothing);

      const values = {
        'Enter weight': '2.5',
        'Length': '40',
        'Width': '30',
        'Height': '20',
      };
      for (final entry in values.entries) {
        await _enter(tester, entry.key, entry.value);
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(FreightEstimatorPage), findsOneWidget);
      expect(find.byType(SkeletonBox), findsNothing);
      for (final entry in values.entries) {
        expect(
          tester.widget<TextField>(_input(entry.key)).controller!.text,
          entry.value,
        );
      }
      // No destination and no product type chosen by default.
      expect(find.text('Select destination'), findsOneWidget);
      expect(find.text('General Cargo'), findsOneWidget);
      expect(find.text('With Battery'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('General Cargo'))
            .getSemanticsData()
            .flagsCollection
            .isChecked,
        isNot(CheckedState.isTrue),
      );
      // Public API: nothing but the options call, without a session.
      expect(f.requests, ['GET $_options']);
      expect(f.http.last.headers['Authorization'], isNull);
    });

    testWidgets('refresh and retry keep loaded product types in flight', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      await _tapText(tester, 'General Cargo');
      await _enter(tester, 'Enter weight', '2.5');
      f.http
        ..enqueue(
          _failure('Options are down', delay: const Duration(seconds: 1)),
        )
        ..enqueue(_optionsReply(delay: const Duration(seconds: 1)));

      f.app.container.invalidate(freightOptionsProvider);
      await tester.pump();
      expect(f.app.container.read(freightOptionsProvider).isRefreshing, isTrue);
      expect(find.byType(SkeletonBox), findsNothing);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('General Cargo'))
            .getSemanticsData()
            .flagsCollection
            .isChecked,
        CheckedState.isTrue,
      );
      expect(
        tester.widget<TextField>(_input('Enter weight')).controller!.text,
        '2.5',
      );

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(serviceUnavailableKey), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.text('General Cargo'), findsOneWidget);
      expect(find.byType(SkeletonBox), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(f.requests, ['GET $_options', 'GET $_options', 'GET $_options']);
    });

    testWidgets('a service failure shows generic copy and Try again reloads', (
      tester,
    ) async {
      final f = _Fixture();
      f.http
        ..enqueue(_failure('Options are down'))
        ..enqueue(_optionsReply(delay: const Duration(seconds: 1)));
      await f.open(tester);
      await tester.pumpAndSettle();
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      expect(find.text('Select destination'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.text('Select destination'), findsOneWidget);
      expect(find.byType(SkeletonBox), findsNWidgets(3));

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(f.requests, ['GET $_options', 'GET $_options']);
      expect(find.text('Select destination'), findsOneWidget);
    });

    testWidgets('not connected shows the server message and disables Search', (
      tester,
    ) async {
      final f = _Fixture();
      f.http.enqueue(
        _optionsReply(
          connected: false,
          message:
              "Shipping estimates aren't available until HioBuy is connected.",
        ),
      );
      await f.open(tester);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Shipping estimates aren't available until HioBuy is connected.",
        ),
        findsOneWidget,
      );
      await tester.tap(_estimateButton);
      await tester.pumpAndSettle();
      expect(f.requests, ['GET $_options']);
      expect(f.toasts, isEmpty);
    });
  });

  group('form', () {
    testWidgets('product type chips share a row at the design width', (
      tester,
    ) async {
      final f = _Fixture();
      f.http.enqueue(
        _optionsReply(
          attributes: [
            {'code': 'general', 'name': 'General'},
            {'code': 'battery', 'name': 'Battery'},
            {'code': 'sensitive', 'name': 'Sensitive goods'},
          ],
        ),
      );
      await f.open(tester);
      await tester.pumpAndSettle();

      expect(_top(tester, 'General'), _top(tester, 'Battery'));
      expect(
        tester.getTopLeft(find.text('Battery')).dx,
        greaterThan(tester.getTopRight(find.text('General')).dx),
      );
      expect(
        _top(tester, 'Sensitive goods'),
        greaterThan(_top(tester, 'General')),
      );
    });

    testWidgets('the destination sheet searches and picks a country', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      await tester.tap(find.bySemanticsLabel('Select destination country'));
      await tester.pumpAndSettle();
      expect(find.text('Select destination'), findsNWidgets(2));
      expect(find.text('United States'), findsOneWidget);
      expect(find.text('Canada'), findsOneWidget);

      await tester.enterText(_input('Search by country name'), 'king');
      await tester.pumpAndSettle();
      expect(find.text('United Kingdom'), findsOneWidget);
      expect(find.text('Canada'), findsNothing);

      await tester.enterText(_input('Search by country name'), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No matching countries'), findsOneWidget);

      await tester.enterText(_input('Search by country name'), 'can');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Canada'));
      await tester.pumpAndSettle();
      expect(find.text('🇨🇦 Canada'), findsOneWidget);
      expect(find.text('Select destination'), findsNothing);
    });

    testWidgets('each missing or malformed input toasts and sends nothing', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);

      await _estimateTap(tester);
      await _pickCountry(tester, 'United States');
      await _estimateTap(tester);
      await _tapText(tester, 'General Cargo');
      await _estimateTap(tester);
      await _enter(tester, 'Enter weight', '0');
      await _estimateTap(tester);
      await _enter(tester, 'Enter weight', '2.5');
      await _enter(tester, 'Length', '40');
      await _estimateTap(tester);
      await _enter(tester, 'Width', '30');
      await _enter(tester, 'Height', '0');
      await _estimateTap(tester);

      expect(f.toasts, [
        'error: Please select a destination country',
        'error: Select product type',
        'error: Please enter a valid weight',
        'error: Please enter a valid weight',
        'error: Please enter all three dimensions or leave them empty',
        'error: Please enter valid dimensions',
      ]);
      expect(f.requests, ['GET $_options']);
    });

    testWidgets('a decimal comma is accepted for the weight', (tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _pickCountry(tester, 'United States');
      await _tapText(tester, 'General Cargo');
      await _enter(tester, 'Enter weight', '2,5');
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect((f.http.last.data as Map)['weightKg'], 2.5);
    });
  });

  group('estimate', () {
    testWidgets('sends the payload without a size, with a busy guard', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply(delay: const Duration(seconds: 1)));
      await _fill(tester);

      await _estimateTap(tester);
      // Searching: only the spinner on the button, a skeleton below.
      final searchingButton = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.button == true &&
            widget.properties.label == 'Searching',
      );
      expect(
        tester.getSemantics(searchingButton),
        matchesSemantics(
          label: 'Searching',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      expect(find.text('Search'), findsNothing);
      final spinner = find.byType(CircularProgressIndicator);
      expect(spinner, findsOneWidget);
      expect(tester.getSize(spinner), const Size.square(18));
      final indicator = tester.widget<CircularProgressIndicator>(spinner);
      expect(indicator.strokeWidth, 2);
      expect(indicator.color, AppColors.onPrimary);
      expect(indicator.backgroundColor, isNull);
      expect(find.byType(SkeletonBox), findsWidgets);
      await tester.tap(spinner);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final posts = [
        for (final request in f.http.requests)
          if (request.method == 'POST') request,
      ];
      expect(posts, hasLength(1));
      expect(posts.single.path, _estimate);
      expect(posts.single.data, {
        'countryCode': 'US',
        'weightKg': 2.5,
        'attribute': 'general',
      });
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Search'), findsOneWidget);
    });

    testWidgets('sends the size when all three are given', (tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _fill(tester);
      await _enter(tester, 'Length', '40');
      await _enter(tester, 'Width', '30');
      await _enter(tester, 'Height', '20.5');
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(f.http.last.data, {
        'countryCode': 'US',
        'weightKg': 2.5,
        'attribute': 'general',
        'lengthCm': 40,
        'widthCm': 30,
        'heightCm': 20.5,
      });
    });

    testWidgets('lists the lines with count, badges, prices and sorting', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('Available Lines'), findsOneWidget);
      expect(find.textContaining('· 3'), findsOneWidget);
      expect(find.text('Price: Low to High'), findsOneWidget);
      // Server price in the display currency (USD by default), reference
      // price in CNY, as returned.
      expect(find.text('USD 32.40'), findsOneWidget);
      expect(find.text('USD 58.90'), findsOneWidget);
      expect(find.text('Ref. CNY 231.60'), findsNWidgets(3));
      expect(find.text('Lowest price'), findsOneWidget);
      expect(find.text('Partial'), findsOneWidget);
      expect(
        find.text('Remote areas may be charged extra after weighing.'),
        findsOneWidget,
      );
      expect(
        find.text('Estimates only. Final freight is set after weighing.'),
        findsOneWidget,
      );
      // A missing ETA draws no row.
      expect(find.text('10–15 days'), findsOneWidget);
      expect(find.text('4–7 days'), findsOneWidget);

      // Ascending: 32.40, 41.20, 58.90.
      expect(
        _top(tester, 'US Economy Air'),
        lessThan(_top(tester, 'US Sensitive Line')),
      );
      expect(
        _top(tester, 'US Sensitive Line'),
        lessThan(_top(tester, 'US Express (DHL)')),
      );

      await _tapText(tester, 'Price: Low to High');
      expect(find.text('Price: High to Low'), findsOneWidget);
      expect(
        _top(tester, 'US Express (DHL)'),
        lessThan(_top(tester, 'US Sensitive Line')),
      );
      expect(
        _top(tester, 'US Sensitive Line'),
        lessThan(_top(tester, 'US Economy Air')),
      );
      // Sorting is local.
      expect(f.requests, ['GET $_options', 'POST $_estimate']);
    });

    testWidgets('every line at the lowest price gets the badge', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(
        _estimateReply(
          quotes: [
            _quote('a', 'Line A', 1000),
            _quote('b', 'Line B', 1000),
            _quote('c', 'Line C', 2500),
          ],
        ),
      );
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(find.text('Lowest price'), findsNWidgets(2));
    });

    testWidgets('shows prices in a non-USD display currency', (tester) async {
      final f = _Fixture(
        overrides: [
          displayCurrencyProvider.overrideWithValue(
            const CurrencyRate(code: 'EUR', unitsPerCnyE8: 12900000),
          ),
        ],
      );
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      // 32.40 USD at 0.14 USD and 0.129 EUR per CNY.
      expect(find.text('€29.85'), findsOneWidget);
      expect(find.text('USD 32.40'), findsNothing);
    });

    testWidgets('changing an input does not query again', (tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      await _enter(tester, 'Enter weight', '9');
      await _tapText(tester, 'With Battery');
      expect(f.requests, ['GET $_options', 'POST $_estimate']);
      expect(find.text('US Economy Air'), findsOneWidget);
    });

    testWidgets('no routes shows the empty state', (tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply(quotes: []));
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(find.text('No shipping routes available'), findsOneWidget);
      expect(
        find.text(
          'Try another product type or destination, or contact us for a quote.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Available Lines'), findsNothing);
    });

    testWidgets('a failure shows the error with Try again', (tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http
        ..enqueue(_failure('Upstream is down', status: 502, code: 'UPSTREAM'))
        ..enqueue(_estimateReply());
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      expect(find.textContaining('Available Lines'), findsNothing);

      await _tapText(tester, 'Try again');
      expect(f.requests, [
        'GET $_options',
        'POST $_estimate',
        'POST $_estimate',
      ]);
      expect(find.text(serviceUnavailableKey), findsNothing);
      expect(find.textContaining('· 3'), findsOneWidget);
    });

    testWidgets('a failure without a server message uses the generic copy', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(FakeReply.text('<html>bad gateway</html>', status: 502));
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('The service is temporarily unavailable Please try again'),
        findsOneWidget,
      );
    });

    testWidgets('a server validation message is toasted as returned', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(
        _failure(
          'Weight is too high for this destination.',
          status: 422,
          code: 'VALIDATION_ERROR',
        ),
      );
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(f.toasts, ['error: Weight is too high for this destination.']);
      expect(find.text('Try again'), findsNothing);
      expect(find.byType(SkeletonBox), findsNothing);
    });

    testWidgets('Reset clears the form and the results', (tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _fill(tester);
      await _enter(tester, 'Length', '40');
      await _enter(tester, 'Width', '30');
      await _enter(tester, 'Height', '20');
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      expect(find.text('US Economy Air'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('US Economy Air'), findsNothing);
      expect(find.text('Select destination'), findsOneWidget);
      expect(find.text('2.5'), findsNothing);
      expect(find.text('40'), findsNothing);
      await _estimateTap(tester);
      expect(f.toasts, ['error: Please select a destination country']);
    });

    testWidgets('Reset during a search ignores the late answer', (
      tester,
    ) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply(delay: const Duration(seconds: 1)));
      await _fill(tester);
      await _estimateTap(tester);
      await tester.tap(find.bySemanticsLabel('Reset'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('US Economy Air'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('line sheet', () {
    Finder economyDetails() => find.bySemanticsLabel('Details: US Economy Air');

    Future<_Fixture> openResults(WidgetTester tester) async {
      final f = _Fixture();
      await f.openReady(tester);
      f.http.enqueue(_estimateReply());
      await _fill(tester);
      await _estimateTap(tester);
      await tester.pumpAndSettle();
      return f;
    }

    Future<void> openLine(WidgetTester tester) async {
      final details = economyDetails();
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('Details reaches the trailing edge of the card content', (
      tester,
    ) async {
      await openResults(tester);
      final details = economyDetails();
      final divider = find.ancestor(
        of: details,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration ==
                  const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.borderHairline),
                    ),
                  ),
        ),
      );
      final chevron = find.descendant(
        of: details,
        matching: find.byType(SvgPicture),
      );
      expect(
        find.descendant(of: details, matching: find.text('Details')),
        findsOneWidget,
      );
      final content = tester.getRect(divider);
      final link = tester.getRect(details);
      expect(link.width, lessThan(content.width));
      expect(link.height, 42);
      expect(link.right, closeTo(content.right, 0.001));
      expect(tester.getRect(chevron).right, closeTo(content.right, 0.001));
    });

    testWidgets('loads the details of the line for the destination', (
      tester,
    ) async {
      final f = await openResults(tester);
      const range = 'Minimum 0.5 kg\nMaximum 30 kg';
      const firstDelivery = 'Home delivery';
      const secondDelivery = 'Pickup available';
      const blankDelivery = ' \t ';
      f.http.enqueue(
        _data(
          _channelData(
            range: range,
            delivery: [firstDelivery, blankDelivery, secondDelivery],
          ),
          delay: const Duration(seconds: 1),
        ),
      );
      await openLine(tester);

      // The header comes from the quote while the details load.
      expect(find.text('US Economy Air'), findsWidgets);
      expect(find.byType(SkeletonBox), findsWidgets);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(f.http.last.path, _channel);
      expect(f.http.last.queryParameters, {'code': 'economy', 'country': 'US'});
      expect(
        find.text('Consolidated air freight with tracking.'),
        findsOneWidget,
      );
      const detailOrder = [
        'Consolidated air freight with tracking.',
        'Weight Range (KG)',
        range,
        'Delivery',
        firstDelivery,
        secondDelivery,
        'Delivery Area',
      ];
      for (final text in detailOrder) {
        expect(find.text(text), findsOneWidget);
      }
      for (var i = 1; i < detailOrder.length; i++) {
        expect(
          _top(tester, detailOrder[i]),
          greaterThan(_top(tester, detailOrder[i - 1])),
        );
      }
      expect(find.text(blankDelivery), findsNothing);
      expect(find.text('Mainland US'), findsOneWidget);
      expect(find.text('+3–5 days'), findsOneWidget);
      expect(find.text('Volume weight'), findsOneWidget);
      expect(
        find.text('Volumetric weight applies, divisor 6000'),
        findsOneWidget,
      );
      expect(find.text('Embargo clause'), findsOneWidget);
      expect(find.text('No branded replicas.'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Extra packing'), findsOneWidget);
      expect(find.text('optional'), findsOneWidget);
      expect(find.text(_serviceDescription), findsOneWidget);
      expect(find.text('Price:'), findsOneWidget);
      final price = find.text('CNY 10.00');
      expect(price, findsOneWidget);
      expect(tester.widget<Text>(price).textDirection, TextDirection.ltr);
      expect(
        _top(tester, _serviceDescription),
        greaterThan(_top(tester, 'Extra packing')),
      );
      expect(
        _top(tester, 'Price:'),
        greaterThan(_top(tester, _serviceDescription)),
      );

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery Area'), findsNothing);
    });

    testWidgets('a name-only service has no optional fields', (tester) async {
      final f = await openResults(tester);
      f.http.enqueue(
        _data(
          _channelData(
            description: null,
            regions: [],
            volumetric: null,
            restrictions: [],
            services: [
              {
                'name': 'Extra packing',
                'mode': ' ',
                'description': '\n ',
                'price': ' ',
              },
            ],
          ),
        ),
      );
      await openLine(tester);
      await tester.pumpAndSettle();

      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Extra packing'), findsOneWidget);
      expect(find.text(' '), findsNothing);
      expect(find.text('\n '), findsNothing);
      expect(find.text('Price:'), findsNothing);
    });

    testWidgets('hides the sections the server leaves empty', (tester) async {
      final f = await openResults(tester);
      f.http.enqueue(
        _data(
          _channelData(
            description: null,
            range: ' \n ',
            regions: [],
            volumetric: null,
            restrictions: [],
            services: [
              {
                'name': ' ',
                'mode': 'mode only',
                'description': '\n ',
                'price': null,
              },
            ],
          ),
        ),
      );
      await openLine(tester);
      await tester.pumpAndSettle();
      for (final title in [
        'Weight Range (KG)',
        'Delivery',
        'Delivery Area',
        'Volume weight',
        'Embargo clause',
        'Services',
      ]) {
        expect(find.text(title), findsNothing, reason: title);
      }
      expect(find.text('mode only'), findsNothing);
      expect(find.byType(SkeletonBox), findsNothing);
    });

    testWidgets('a failure shows Try again inside the sheet', (tester) async {
      final f = await openResults(tester);
      f.http
        ..enqueue(_failure('Details unavailable', status: 409))
        ..enqueue(_data(_channelData()));
      await openLine(tester);
      await tester.pumpAndSettle();
      expect(find.text('Details unavailable'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Details unavailable'), findsNothing);
      expect(find.text('Delivery Area'), findsOneWidget);
    });
  });
}
