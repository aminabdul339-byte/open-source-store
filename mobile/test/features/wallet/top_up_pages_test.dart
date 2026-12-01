import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/api/dio_provider.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/core/ui/in_app_browser.dart';
import 'package:jiyun_app_client/features/auth/data/auth_repository.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/me/me_page.dart';
import 'package:jiyun_app_client/features/payment/data/purchase_payment_repository.dart';
import 'package:jiyun_app_client/features/payment/purchase_payment_page.dart';
import 'package:jiyun_app_client/features/product/widgets/image_preview.dart';
import 'package:jiyun_app_client/features/wallet/top_up/bank_top_up_page.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_data.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_footer.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_method_page.dart';
import 'package:jiyun_app_client/features/wallet/top_up/top_up_submitted_page.dart';
import 'package:jiyun_app_client/gen/payments/models/bank_account.dart';
import 'package:jiyun_app_client/gen/payments/models/payment_options.dart';
import 'package:jiyun_app_client/shared/widgets/app_spinner.dart';
import 'package:jiyun_app_client/shared/widgets/app_tab_bar.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_adapter.dart';
import '../auth/auth_test_support.dart';
import '../home/home_test_support.dart';
import '../me/me_test_support.dart' show fakeMe, meSummaryOverrides;
import '../payment/payment_test_support.dart';

const _bank = BankAccount(
  id: 'bank-hk',
  label: 'HSBC Hong Kong (USD)',
  bankName: 'HSBC Hong Kong',
  accountHolder: 'Example Trading',
  accountNumber: '123-456',
  swift: 'TESTHKHH',
  country: 'Hong Kong',
  currency: 'USD',
  instructions: 'Use your member ID as the transfer reference.',
);

const _stripePath = '/api/wallet/top-up/stripe';
const _transferPath = '/api/wallet/bank-transfers';
final _receiptPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

FakeReply _options({
  bool card = true,
  bool bank = true,
  Duration delay = Duration.zero,
}) => FakeReply.json({
  'data': PaymentOptions(
    currency: 'USD',
    stripe: true,
    publishableKey: null,
    cardTopup: card,
    bank: bank,
    bankAccounts: [
      _bank,
      _bank.copyWith(id: 'bank-wise', label: 'Wise (USD)'),
    ],
    bankDetails: null,
    minTopupFen: 1000,
    maxTopupFen: 10000,
  ).toJson(),
  'requestId': 'options',
}, delay: delay);

FakeReply _failure(String message) => FakeReply.json({
  'error': {'code': 'TEST', 'message': message},
  'requestId': 'failure',
}, status: 422);

FakeReply _receipt({Duration delay = Duration.zero}) => FakeReply.json({
  'data': {'id': 'transfer', 'publicId': 'BT-123', 'status': 'pending'},
  'requestId': 'submitted',
}, delay: delay);

XFile _image(String name, [String? mimeType]) => XFile.fromData(
  Uint8List.fromList([1, 2, 3]),
  path: name,
  mimeType: mimeType,
);

class _Fixture {
  final http = FakeHttpClientAdapter();
  final cashier = FakePaymentRepository();
  final browserUrls = <Uri>[];
  int walletReads = 0;
  int balance = 4000;
  XFile? image;
  late final HomeFixture app;

  GoRouter get router => app.container.read(routerProvider);

  Future<void> open(WidgetTester tester, {bool order = false}) async {
    startAtHome(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = order
        ? const PurchasePaymentRoute(orderId: testOrderId).location
        : const MeRoute().location;
    final repo = MockAuthRepository();
    when(repo.fetchMe).thenAnswer((_) async => fakeMe());
    app = HomeFixture(
      token: 'token',
      extraOverrides: [
        authRepositoryProvider.overrideWithValue(repo),
        dioProvider.overrideWithValue(
          Dio(BaseOptions(baseUrl: 'https://api.test'))
            ..httpClientAdapter = http,
        ),
        paymentBrowserProvider.overrideWithValue(
          (url) async => browserUrls.add(url),
        ),
        transferProofPickerProvider.overrideWithValue(() async => image),
        purchasePaymentRepositoryProvider.overrideWithValue(cashier),
        ...meSummaryOverrides(
          wallet: () async {
            walletReads++;
            return MeWallet(balanceMinor: balance, currency: 'USD');
          },
        ),
      ],
    );
    await tester.pumpWidget(await app.app());
    await tester.pumpAndSettle();
  }

  Future<void> method(
    WidgetTester tester, {
    String amount = '50',
    String? purchase,
  }) async {
    final target = TopUpMethodRoute(amount: amount, purchase: purchase);
    unawaited(router.push<bool>(target.location));
    await tester.pump();
  }

  Iterable<RequestOptions> requests(String path) =>
      http.requests.where((request) => request.path == path);
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _openTransfer(WidgetTester tester, _Fixture f) async {
  f.http.enqueue(_options(card: false));
  await f.method(tester);
  await tester.pumpAndSettle();
  await _tap(tester, 'Pay Now');
  expect(find.byType(BankTopUpPage), findsOneWidget);
}

Future<void> _enterReceipt(
  WidgetTester tester,
  _Fixture f, {
  String? remark,
}) async {
  await tester.drag(find.byType(ListView), const Offset(0, -650));
  await tester.pumpAndSettle();
  await tester.enterText(_account, '  member-123  ');
  if (remark != null) {
    await tester.enterText(
      find.widgetWithText(TextField, 'Please enter remark'),
      remark,
    );
  }
  f.image = _image('receipt.JPEG');
  await tester.tap(find.byTooltip('Upload transfer receipt'));
  await tester.pumpAndSettle();
}

Finder get _account => find.widgetWithText(TextField, 'Please enter account');

Color _accountBorder(WidgetTester tester) => tester
    .widget<TextField>(_account)
    .decoration!
    .enabledBorder!
    .borderSide
    .color;

Color _proofBorder(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.foregroundPainter is TransferProofBorder,
    ),
  );
  return (paint.foregroundPainter! as TransferProofBorder).color;
}

Future<void> _resume(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

void main() {
  homeTestSetUp();

  testWidgets('method loading, server error, retry and data', (tester) async {
    final f = _Fixture();
    await f.open(tester);
    f.http.enqueue(
      FakeReply.json(
        {
          'error': {'code': 'TEST', 'message': 'Try the payment options again'},
          'requestId': 'options-error',
        },
        status: 503,
        delay: const Duration(seconds: 1),
      ),
    );
    await f.method(tester);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SkeletonBox), findsNWidgets(4));
    expect(find.byType(TopUpFooter), findsNothing);
    expect(find.text('Actual Payable:'), findsNothing);
    expect(find.text('Pay Now'), findsNothing);
    expect(find.byType(AppTabBar), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(serviceUnavailableKey), findsOneWidget);
    expect(find.byType(TopUpFooter), findsNothing);
    expect(find.text('Pay Now'), findsNothing);
    f.http.enqueue(_options());
    await _tap(tester, 'Try again');
    expect(find.text('Online Payment'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text(_bank.label), findsOneWidget);
    expect(find.text('Wise (USD)'), findsOneWidget);
    expect(find.text('USD 50.00'), findsOneWidget);
    expect(find.text('Recharge Amount USD 50.00'), findsOneWidget);
    expect(find.byType(TopUpFooter), findsOneWidget);
    expect(find.text('Pay Now'), findsOneWidget);

    f.http.enqueue(_options(delay: const Duration(seconds: 1)));
    f.app.container.invalidate(topUpOptionsProvider);
    await tester.pump();
    expect(find.byType(TopUpFooter), findsNothing);
    expect(find.text('Pay Now'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(TopUpFooter), findsOneWidget);
    expect(find.text('Pay Now'), findsOneWidget);
  });

  testWidgets('bank transfer waits for options before showing its footer', (
    tester,
  ) async {
    final f = _Fixture();
    await f.open(tester);
    f.http.enqueue(_options(card: false, delay: const Duration(seconds: 1)));
    final route = BankTopUpRoute(amount: '50', bankAccountId: _bank.id);
    unawaited(f.router.push<String>(route.location));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(AppSpinner), findsOneWidget);
    expect(find.byType(TopUpFooter), findsNothing);
    expect(find.text('Actual Payable:'), findsNothing);
    expect(find.text('Submit'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(TopUpFooter), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
  });

  testWidgets(
    'with cardTopup off the first bank is selected even when order Stripe is enabled',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      await _openTransfer(tester, f);
      expect(find.text(_bank.label), findsOneWidget);
      expect(find.text('HSBC Hong Kong · USD'), findsOneWidget);
      expect(find.text('Stripe'), findsNothing);
      expect(f.requests(_stripePath), isEmpty);
    },
  );

  testWidgets(
    'bank disabled ignores returned bank accounts and shows unsupported when cardTopup is off',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      f.http.enqueue(_options(card: false, bank: false));
      await f.method(tester);
      await tester.pumpAndSettle();
      expect(find.text('Unsupported payment method'), findsOneWidget);
      expect(find.byType(TopUpFooter), findsNothing);
      expect(find.text('Pay Now'), findsNothing);
      expect(find.text('Stripe'), findsNothing);
      expect(find.text(_bank.label), findsNothing);
    },
  );

  for (final amount in ['9.99', '100.01']) {
    testWidgets('out of range amount $amount shows the site toast', (
      tester,
    ) async {
      final f = _Fixture();
      await f.open(tester);
      f.http.enqueue(_options());
      await f.method(tester, amount: amount);
      await tester.pumpAndSettle();
      await _tap(tester, 'Pay Now');
      expect(f.app.toaster.messages, ['error: Invalid recharge amount.']);
      expect(f.requests(_stripePath), isEmpty);
      expect(find.byType(BankTopUpPage), findsNothing);
    });
  }

  testWidgets('a missing or malformed amount does not load options', (
    tester,
  ) async {
    final f = _Fixture();
    await f.open(tester);
    for (final (amount, message) in [
      (
        '',
        'Missing recharge amount, please click Top UP on the wallet page to select the amount.',
      ),
      ('1.234', 'Invalid recharge amount.'),
    ]) {
      await f.method(tester, amount: amount);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      f.router.pop();
      await tester.pumpAndSettle();
    }
    expect(f.http.requests, isEmpty);
  });

  testWidgets(
    'default Stripe guards double taps, uses server defaults and returns to Me on resume',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      final originalReads = f.walletReads;
      f.http.enqueue(_options());
      f.http.enqueue(
        FakeReply.json({
          'data': {'url': testCheckoutUrl},
          'requestId': 'stripe-top-up',
        }, delay: const Duration(seconds: 1)),
      );
      await f.method(tester, amount: '10');
      await tester.pumpAndSettle();
      final pay = tester.getCenter(find.text('Pay Now'));
      await tester.tapAt(pay);
      await tester.tapAt(pay);
      await tester.pump(const Duration(milliseconds: 300));
      expect(f.requests(_stripePath).single.data, {'amountFen': 1000});
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tapAt(pay);
      await tester.pump(const Duration(seconds: 1));
      expect(f.browserUrls, [Uri.parse(testCheckoutUrl)]);
      expect(find.byType(TopUpMethodPage), findsOneWidget);
      expect(f.walletReads, originalReads);

      f.balance = 5000;
      await _resume(tester);
      expect(find.byType(MePage), findsOneWidget);
      expect(find.text('50.00'), findsOneWidget);
      expect(f.walletReads, greaterThan(originalReads));
      expect(f.requests(_stripePath), hasLength(1));
      expect(find.text('Card top-up is awaiting confirmation'), findsNothing);
      expect(find.byType(TopUpSubmittedPage), findsNothing);
      expect(f.app.toaster.messages, isEmpty);
    },
  );

  testWidgets('cashier Stripe return refreshes the same order and wallet', (
    tester,
  ) async {
    final f = _Fixture();
    await f.open(tester, order: true);
    final originalReads = f.walletReads;
    f.http.enqueue(_options(bank: false));
    f.http.enqueue(
      FakeReply.json({
        'data': {'url': testCheckoutUrl},
        'requestId': 'stripe-top-up',
      }),
    );
    await _tap(tester, 'Top Up');
    await _tap(tester, 'Recharge');
    expect(find.text('USD 66.36'), findsOneWidget);
    expect(find.text('Transfer'), findsNothing);
    await tester.tap(find.text('Pay Now'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(f.browserUrls, [Uri.parse(testCheckoutUrl)]);
    f.balance = 14000;
    await _resume(tester);
    expect(
      tester
          .widget<PurchasePaymentPage>(find.byType(PurchasePaymentPage))
          .orderId,
      testOrderId,
    );
    expect(find.text('USD 140.00'), findsOneWidget);
    expect(f.cashier.orderReads, [testOrderId, testOrderId]);
    expect(f.walletReads, greaterThan(originalReads));
    expect(f.cashier.statusReads, isEmpty);
    expect(f.app.toaster.messages, isEmpty);
  });

  testWidgets(
    'Stripe reports server errors and rejects an unsafe checkout URL',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      f.http.enqueue(_options());
      f.http.enqueue(_failure('Card top-up is turned off.'));
      f.http.enqueue(
        FakeReply.json({
          'data': {'url': 'http://checkout.stripe.com/example'},
          'requestId': 'stripe-top-up',
        }),
      );
      await f.method(tester);
      await tester.pumpAndSettle();
      await _tap(tester, 'Pay Now');
      await _tap(tester, 'Pay Now');
      expect(f.app.toaster.messages, [
        'error: Card top-up is turned off.',
        'error: Payment failed',
      ]);
      expect(f.browserUrls, isEmpty);
    },
  );

  testWidgets(
    'selecting another bank opens its detail, with clipboard and instructions',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      f.http.enqueue(_options());
      await f.method(tester);
      await tester.pumpAndSettle();
      await _tap(tester, 'Wise (USD)');
      await _tap(tester, 'Pay Now');
      expect(find.text('Wise (USD)'), findsOneWidget);
      expect(
        find.text('Use your member ID as the transfer reference.'),
        findsOneWidget,
      );
      final clipboard = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clipboard.add(call.arguments);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.tap(find.byTooltip('Copy Account'));
      await tester.pumpAndSettle();
      expect(clipboard, [
        {'text': '123-456'},
      ]);
      expect(f.app.toaster.messages, ['success: Copied successfully']);
    },
  );

  testWidgets(
    'validates account and proof, outlines missing fields, rejects formats and removes a receipt',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      await _openTransfer(tester, f);
      await tester.drag(find.byType(ListView), const Offset(0, -650));
      await tester.pumpAndSettle();
      await _tap(tester, 'Submit');
      expect(f.app.toaster.messages.last, 'error: Please enter account');
      expect(_accountBorder(tester), AppColors.primary);
      expect(_proofBorder(tester), AppColors.primary);
      await tester.enterText(_account, 'reference');
      await _tap(tester, 'Submit');
      expect(f.app.toaster.messages.last, 'error: Please upload image(s)');
      expect(_accountBorder(tester), AppColors.divider);

      f.image = _image('receipt.webp', 'image/webp');
      await tester.tap(find.byTooltip('Upload transfer receipt'));
      await tester.pumpAndSettle();
      expect(
        f.app.toaster.messages.last,
        'error: Invalid file format. Please upload PNG/JPG/JPEG image files',
      );
      expect(_proofBorder(tester), AppColors.primary);
      expect(f.requests(_transferPath), isEmpty);

      final bankPage = tester.element(find.byType(BankTopUpPage));
      await tester.runAsync(
        () => precacheImage(MemoryImage(_receiptPng), bankPage),
      );
      f.image = XFile.fromData(
        _receiptPng,
        path: 'receipt.png',
        mimeType: 'image/png',
      );
      await tester.tap(find.byTooltip('Upload transfer receipt'));
      await tester.pumpAndSettle();
      expect(_proofBorder(tester), AppColors.divider);

      final thumbnail = find.bySemanticsLabel('Preview image');
      final thumbnailImage = find.descendant(
        of: thumbnail,
        matching: find.byType(Image),
      );
      final image = tester.widget<Image>(thumbnailImage);
      expect(image.image, MemoryImage(_receiptPng));
      expect(image.fit, BoxFit.cover);
      expect(tester.getSize(thumbnailImage), const Size.square(72));
      expect(
        tester
            .widget<RawImage>(
              find.descendant(
                of: thumbnailImage,
                matching: find.byType(RawImage),
              ),
            )
            .image,
        isNotNull,
      );

      await tester.tap(thumbnail);
      await tester.pumpAndSettle();
      final preview = find.byType(ImagePreviewPage);
      expect(preview, findsOneWidget);
      final previewImage = find.descendant(
        of: preview,
        matching: find.byType(Image),
      );
      expect(
        tester.widget<Image>(previewImage).image,
        MemoryImage(_receiptPng),
      );
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Remove image'));
      await tester.pumpAndSettle();
      expect(preview, findsNothing);
      expect(thumbnail, findsNothing);
      expect(_proofBorder(tester), AppColors.primary);
      expect(find.byTooltip('Upload transfer receipt'), findsOneWidget);
    },
  );

  testWidgets(
    'multipart sends the website fields once and Done returns to Me',
    (tester) async {
      final f = _Fixture();
      await f.open(tester);
      await _openTransfer(tester, f);
      await _enterReceipt(tester, f, remark: '  order reference  ');
      f.http.enqueue(_receipt(delay: const Duration(seconds: 1)));
      final submit = tester.getCenter(find.text('Submit'));
      await tester.tapAt(submit);
      await tester.tapAt(submit);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tapAt(submit);
      final form = f.requests(_transferPath).single.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'amountFen': '5000',
        'bankAccountId': _bank.id,
        'reference': 'member-123',
        'proofNote': 'order reference',
      });
      expect(form.files.single.key, 'proof');
      expect(form.files.single.value.filename, 'receipt.JPEG');
      expect(form.files.single.value.contentType.toString(), 'image/jpeg');
      expect(form.files.single.value.length, 3);

      final thumbnail = find.bySemanticsLabel('Preview image');
      final preview = find.byType(ImagePreviewPage);
      await tester.tap(find.byTooltip('Remove image'));
      await tester.pump();
      expect(thumbnail, findsOneWidget);
      expect(preview, findsNothing);
      await tester.tap(thumbnail);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(preview, findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(preview, findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Application submitted'), findsOneWidget);
      expect(
        find.text(
          'USD 50.00 will be added to your balance after our team confirms the transfer.',
        ),
        findsOneWidget,
      );
      expect(find.byType(BankTopUpPage), findsNothing);
      expect(f.requests(_transferPath), hasLength(1));
      await _tap(tester, 'Done');
      expect(find.byType(MePage), findsOneWidget);
      expect(find.byType(TopUpMethodPage), findsNothing);
      expect(find.text('40.00'), findsOneWidget);
    },
  );

  testWidgets(
    'bank error keeps the proof; system Back from submitted returns to the original cashier',
    (tester) async {
      final f = _Fixture();
      await f.open(tester, order: true);
      f.http.enqueue(_options(card: false));
      await _tap(tester, 'Top Up');
      await _tap(tester, 'Recharge');
      await _tap(tester, 'Pay Now');
      await _enterReceipt(tester, f, remark: '   ');
      f.http.enqueue(_failure('Proof storage is temporarily unavailable.'));
      await _tap(tester, 'Submit');
      expect(f.app.toaster.messages, [
        'error: Proof storage is temporarily unavailable.',
      ]);
      expect(find.byTooltip('Remove image'), findsOneWidget);
      expect(find.byType(TopUpSubmittedPage), findsNothing);
      f.http.enqueue(_receipt());
      await _tap(tester, 'Submit');
      expect(find.byType(TopUpSubmittedPage), findsOneWidget);
      final form = f.requests(_transferPath).last.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'amountFen': '6636',
        'bankAccountId': _bank.id,
        'reference': 'member-123',
      });
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BankTopUpPage), findsNothing);
      expect(find.byType(TopUpMethodPage), findsNothing);
      expect(
        tester
            .widget<PurchasePaymentPage>(find.byType(PurchasePaymentPage))
            .orderId,
        testOrderId,
      );
      expect(f.cashier.orderReads, [testOrderId, testOrderId]);
    },
  );
}
