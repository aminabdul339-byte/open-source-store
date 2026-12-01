import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';

import '../../support/fake_adapter.dart';
import '../home/home_test_support.dart';

const parcelCreatedAt = '2026-11-20T14:32:08.000Z';

/// A package as `GET /api/packages` and `/{id}` return it.
Map<String, Object?> parcelJson({
  String id = 'pk1',
  String publicId = 'PKG-20261120-0318',
  String tracking = 'SF1423987650123',
  String packageStatus = 'STORED',
  bool eligible = true,
  String? ineligibleReason,
  int? weight = 850,
  int? length = 320,
  int? width = 200,
  int? height = 120,
  String? productName = 'Sneakers',
  List<Map<String, Object?>>? goods,
  List<String> attributes = const ['General Cargo'],
  int? freeDays = 24,
  bool storageWarning = false,
  int storageFeeFen = 0,
  List<String> photos = const [],
  Map<String, Object?>? exception,
  List<Map<String, Object?>> vas = const [],
  List<Map<String, Object?>>? timeline,
  Map<String, Object?>? status,
  int? declaredValueFen = 2490,
  String? notes,
}) => {
  'id': id,
  'publicId': publicId,
  'domesticTrackingNumber': tracking,
  'courier': 'SF Express',
  'packageStatus': packageStatus,
  'weightGrams': weight,
  'lengthMm': length,
  'widthMm': width,
  'heightMm': height,
  'volumetricWeightGrams': null,
  'productName': productName,
  'sellerPlatform': 'Taobao',
  'notes': notes,
  'quantity': 1,
  'declaredValueFen': declaredValueFen,
  'declaredCurrency': 'USD',
  'goodsItems':
      goods ??
      [
        {'name': 'Running shoes', 'quantity': 1, 'imageUrl': null},
      ],
  'conditionStatus': exception == null ? 'NORMAL' : 'EXCEPTION',
  'displayStatus':
      status ?? {'key': 'stored', 'label': 'Stored', 'tone': 'success'},
  'receivedAt': parcelCreatedAt,
  'createdAt': parcelCreatedAt,
  'cargoAttributes': attributes,
  'eligible': eligible,
  'ineligibleReason': ineligibleReason,
  'photoCount': photos.length,
  'photos': [
    for (var i = 0; i < photos.length; i++)
      {
        'id': 'ph$i',
        'type': 'QC',
        'label': 'QC $i',
        'url': photos[i],
        'createdAt': parcelCreatedAt,
      },
  ],
  'freeStorageDays': 30,
  'freeStorageRemainingDays': freeDays,
  'storageWarning': storageWarning,
  'storageFeeFen': storageFeeFen,
  'exception': exception,
  'vasRequests': vas,
  'timeline': ?timeline,
};

Map<String, Object?> shipmentJson({
  String id = 's1',
  String publicId = 'SHP-20261124-0102',
  String status = 'CONSOLIDATING',
  String? trackingNumber,
  int? weight,
  int? length,
  int? width,
  int? height,
  int amountFen = 0,
  String? currency = 'USD',
  String? line = 'DHL Express (Air)',
  List<String> photos = const [],
}) => {
  'id': id,
  'publicId': publicId,
  'status': status,
  'displayStatus': {
    'key': status.toLowerCase(),
    'label': 'Server $status',
    'tone': 'info',
  },
  'createdAt': parcelCreatedAt,
  'trackingNumber': ?trackingNumber,
  'canCancel': false,
  'packageCount': 1,
  'packages': [],
  'finalWeightGrams': weight,
  'finalLengthMm': length,
  'finalWidthMm': width,
  'finalHeightMm': height,
  'amountFen': amountFen,
  'photos': [
    for (var i = 0; i < photos.length; i++)
      {
        'id': 'sp$i',
        'type': 'PACKING',
        'label': 'Pack $i',
        'url': photos[i],
        'createdAt': parcelCreatedAt,
      },
  ],
  'cartons': [],
  if (line != null && currency != null)
    'shippingMethod': {
      'routeCode': 'dhl',
      'routeName': line,
      'currency': currency,
      'description': '',
      'estimatedDaysMin': 3,
      'estimatedDaysMax': 5,
      'estimatedMinFen': 0,
      'estimatedMaxFen': 0,
    },
};

FakeReply pageReply(
  List<Map<String, Object?>> items, {
  int page = 1,
  int pageSize = 50,
  int? total,
}) => FakeReply.json({
  'data': {
    'items': items,
    'page': page,
    'pageSize': pageSize,
    'total': total ?? items.length,
  },
  'requestId': 'req_page',
});

FakeReply dataReply(Object? data, {Duration delay = Duration.zero}) =>
    FakeReply.json({'data': data, 'requestId': 'req_data'}, delay: delay);

FakeReply failureReply(
  String message, {
  int status = 503,
  Duration delay = Duration.zero,
}) => FakeReply.json(
  {
    'error': {'code': 'UNAVAILABLE', 'message': message},
  },
  status: status,
  delay: delay,
);

/// The whole app opened on a Forwarding route with a fake network.
class ForwardingFixture {
  ForwardingFixture({
    this.token = 'stored',
    this.overrides = const [],
    this.navCounts = (warehouseParcels: 0, unpaidShipments: 0),
  });

  final http = FakeHttpClientAdapter();
  final String? token;
  final List<Override> overrides;

  /// What `/api/nav` answers (the tab counts).
  final ({int warehouseParcels, int unpaidShipments}) navCounts;
  int navReads = 0;
  late HomeFixture app;

  /// Requests of the list endpoints, in order.
  List<RequestOptions> get parcelRequests => [
    for (final request in http.requests)
      if (request.path == '/api/packages') request,
  ];

  List<RequestOptions> get shipmentRequests => [
    for (final request in http.requests)
      if (request.path == '/api/shipments') request,
  ];

  /// The location on top: a pushed page counts (`currentConfiguration` of
  /// go_router keeps the base location).
  String get location {
    final list = app.container
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration;
    final last = list.last;
    return (last is ImperativeRouteMatch ? last.matches.uri : list.uri)
        .toString();
  }

  Future<void> open(
    WidgetTester tester,
    String location, {
    double height = 2400,
  }) async {
    startAtHome(tester);
    tester.view.physicalSize = Size(390, height);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    app = HomeFixture(
      token: token,
      extraOverrides: [
        meNavCountsProvider.overrideWith((ref) async {
          navReads++;
          return navCounts;
        }),
        ...overrides,
      ],
    );
    final widget = await app.app();
    app.container.read(dioProvider).httpClientAdapter = http;
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump();
  }
}

/// Skeletons animate forever, so `pumpAndSettle` would time out while one is
/// showing: pump a few frames instead.
Future<void> settleFrames(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
