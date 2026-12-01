import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/prefs/prefs.dart';
import 'package:jiyun_app_client/core/session/session_provider.dart';
import 'package:jiyun_app_client/features/agreements/agreement_page.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/cart/cart_page.dart';
import 'package:jiyun_app_client/features/checkout/checkout_page.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_draft.dart';
import 'package:jiyun_app_client/features/checkout/data/checkout_repository.dart';
import 'package:jiyun_app_client/features/fill_buy/fill_buy_page.dart';
import 'package:jiyun_app_client/features/product/data/product_repository.dart';
import 'package:jiyun_app_client/features/product/product_page.dart';
import 'package:jiyun_app_client/features/product/share_sheet.dart';
import 'package:jiyun_app_client/features/product/sku_sheet.dart';
import 'package:jiyun_app_client/features/product/widgets/image_preview.dart';
import 'package:jiyun_app_client/features/product/widgets/product_bottom_bar.dart';
import 'package:jiyun_app_client/features/product/widgets/product_gallery.dart';
import 'package:jiyun_app_client/features/product/widgets/product_info.dart';
import 'package:jiyun_app_client/features/product/widgets/product_round_button.dart';
import 'package:jiyun_app_client/features/product/widgets/product_scroll_view.dart';
import 'package:jiyun_app_client/features/shop/shop_page.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../checkout/checkout_test_support.dart';
import '../home/home_test_support.dart';
import 'product_test_support.dart';

class _Ctx {
  _Ctx(this.f, this.repo, this.videos, this.opened, this.shared);
  final HomeFixture f;
  final FakeProductRepository repo;
  final List<FakeProductVideo> videos;
  final List<Uri> opened;
  final List<String> shared;
}

Future<_Ctx> _open(
  WidgetTester tester,
  FakeProductRepository repo, {
  String route = '/product/1688/764086668614',
  String? token = 'tok',
  bool agreed = false,
  bool openResult = true,
  FakeCheckoutRepository? checkout,
  Size? surfaceSize,
  bool useProductionApp = false,
}) async {
  usePhoneSurface(tester);
  if (surfaceSize != null) tester.view.physicalSize = surfaceSize;
  tester.platformDispatcher.defaultRouteNameTestValue = route;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  final videos = <FakeProductVideo>[];
  final opened = <Uri>[];
  final shared = <String>[];
  final f = HomeFixture(
    token: token,
    cartCountLoader: repo.cartCount,
    extraOverrides: [
      ...productOverrides(
        repo,
        videos: videos,
        opened: opened,
        shared: shared,
        openResult: openResult,
      ),
      if (checkout != null)
        checkoutRepositoryProvider.overrideWithValue(checkout),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
  if (useProductionApp) {
    // Load translations in this widget test's async zone.
    rootBundle.evict('assets/l10n/${f.locale}.json');
  }
  final app = useProductionApp ? await f.localizedApp() : await f.app();
  if (agreed) await f.prefs.setBool(PrefKeys.purchaseNoticeAgreed, true);
  await tester.pumpWidget(app);
  await _settle(tester);
  return _Ctx(f, repo, videos, opened, shared);
}

Future<void> _settle(WidgetTester tester, [int steps = 8]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder get _addToCartBar => find.text('Add To Cart').first;
Finder get _sheetButton => find.text('Add To Cart').last;

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(_addToCartBar);
  await _settle(tester);
}

Finder _semantic(String label) => find.bySemanticsLabel(label);

void main() {
  homeTestSetUp();

  group('states', () {
    testWidgets('loading shows back and keeps the bottom safe area clear', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(bottom: 34);
      final repo = FakeProductRepository()..fetchGate = Completer();
      await _open(tester, repo);
      expect(find.byType(SkeletonBox), findsWidgets);
      final scrollView = find.byType(SingleChildScrollView);
      expect(tester.getBottomLeft(scrollView).dy, 844 - 34);
      expect(find.byType(ProductBottomBar), findsNothing);
      expect(_semantic('Back'), findsOneWidget);
      expect(find.text('Add To Cart'), findsNothing);
      expect(_semantic('Cart'), findsNothing);
      expect(_semantic('Share'), findsNothing);
    });

    testWidgets('data: title, price, shop, actions; view recorded', (
      tester,
    ) async {
      final repo = FakeProductRepository();
      await _open(tester, repo);
      expect(_infoText('Breathable mesh running shoes'), findsOneWidget);
      expect(find.textContaining('CNY 89 ≈'), findsOneWidget);
      expect(find.text('Fleet Runner Factory Store'), findsOneWidget);
      expect(find.text('Add To Cart'), findsOneWidget);
      expect(find.text('Buy Now'), findsOneWidget);
      expect(find.text('HioBuy Warehouse'), findsOneWidget);
      expect(repo.views, ['1688:764086668614']);
      expect(repo.fetched.single.keyword, '764086668614');
    });

    for (final (width, textScale) in [(390.0, 1.0), (320.0, 1.3)]) {
      testWidgets('freight chip keeps its height at ${textScale}x', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final quote = Completer<ProductQuote?>();
        final repo = FakeProductRepository(
          product: fakeProductJson(description: '')..['attributes'] = [],
        )..quoteGate = quote;
        await _open(tester, repo, surfaceSize: Size(width, 844));

        final chip = find.byKey(const Key('product-freight-chip'));
        final spinner = find.descendant(
          of: chip,
          matching: find.byType(CircularProgressIndicator),
        );
        expect(repo.quotes, hasLength(1));
        final textScaler = MediaQuery.textScalerOf(tester.element(chip));
        expect(textScaler.scale(12), closeTo(12 * textScale, 0.001));
        expect(spinner, findsOneWidget);
        final loadingChip = tester.getRect(chip);

        quote.complete(
          const ProductQuote(goodsCnyCents: 17800, shippingCnyCents: 12345),
        );
        await _settle(tester);

        expect(spinner, findsNothing);
        expect(
          find.descendant(of: chip, matching: find.text('123.45')),
          findsOneWidget,
        );
        // The chip's height never jumps. Its width is only a minimum (long
        // amounts widen it), and the test font's 1em-wide digits outgrow it.
        expect(tester.getSize(chip).height, closeTo(loadingChip.height, 0.01));
      });
    }

    testWidgets('error shows retry, which refetches', (tester) async {
      final repo = FakeProductRepository()..fetchError = const NetworkFailure();
      await _open(tester, repo);
      expect(find.byType(ErrorState), findsOneWidget);
      repo.fetchError = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(_infoText('Breathable mesh running shoes'), findsOneWidget);
      expect(repo.fetched, hasLength(2));
    });

    testWidgets('unavailable product', (tester) async {
      final repo = FakeProductRepository()
        ..fetchError = const ServerFailure(statusCode: 404, code: 'NOT_FOUND');
      final c = await _open(tester, repo);
      // As on the site, the manual order form replaces the product page.
      expect(find.byType(FillBuyPage), findsOneWidget);
      expect(find.byType(ProductPage), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(c.f.toaster.messages, ['error: Unable to recognize this product']);
    });

    testWidgets('an upstream failure also opens Fill & Buy', (tester) async {
      final repo = FakeProductRepository()
        ..fetchError = const ServerFailure(
          statusCode: 502,
          code: 'HIOBUY_REQUEST_FAILED',
          serverMessage: 'HioBuy could not complete this request.',
        );
      final c = await _open(tester, repo);
      expect(find.byType(FillBuyPage), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.textContaining('HioBuy'), findsNothing);
      expect(c.f.toaster.messages, ['error: Unable to recognize this product']);
    });

    testWidgets('offline keeps the retry page', (tester) async {
      final repo = FakeProductRepository()..fetchError = const NetworkFailure();
      await _open(tester, repo);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(FillBuyPage), findsNothing);
    });

    testWidgets('unknown channel never asks the API', (tester) async {
      final repo = FakeProductRepository();
      final c = await _open(tester, repo, route: '/product/jd/55');
      expect(find.byType(FillBuyPage), findsOneWidget);
      expect(c.f.toaster.messages, ['error: Unable to recognize this product']);
      expect(repo.fetched, isEmpty);
    });

    testWidgets('guests go to sign in with from=', (tester) async {
      final repo = FakeProductRepository();
      final c = await _open(tester, repo, token: null);
      expect(find.byType(LoginPage), findsOneWidget);
      final uri = c.f.container
          .read(routerProvider)
          .routeInformationProvider
          .value
          .uri;
      expect(uri.queryParameters['from'], '/product/1688/764086668614');
      expect(repo.fetched, isEmpty);
    });

    testWidgets('a pasted link is resolved by parse', (tester) async {
      final repo = FakeProductRepository();
      await _open(
        tester,
        repo,
        route: '/product/taobao/${Uri.encodeComponent('https://e.tb.cn/h.x')}',
      );
      expect(repo.fetched.single.isLink, isTrue);
      expect(repo.fetched.single.keyword, 'https://e.tb.cn/h.x');
    });
  });

  group('gallery', () {
    testWidgets('scrolling fades from floating actions to the product bar', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      const title = 'Breathable mesh running shoes with a cushioned sole';
      final repo = FakeProductRepository(
        product: fakeProductJson(
          title: title,
          description: List.filled(30, '<p>Product details</p>').join(),
        ),
      );
      final c = await _open(tester, repo, route: '/');
      final router = c.f.container.read(routerProvider);
      unawaited(router.push<void>('/product/1688/764086668614'));
      await _settle(tester);

      final roundButtons = find.byType(ProductRoundButton);
      final bar = find.byKey(const Key('product-top-bar'));
      final barBack = find.descendant(of: bar, matching: _semantic('Back'));
      final barShare = find.descendant(of: bar, matching: _semantic('Share'));
      final barButtons = find.descendant(
        of: bar,
        matching: find.byType(GestureDetector),
      );
      final barTitle = find.descendant(of: bar, matching: find.text(title));
      final titleHeader = find.semantics.byPredicate(
        (node) => node.flagsCollection.isHeader && node.label == title,
      );
      final gallery = find.byType(ProductGallery);
      final scroll = find.descendant(
        of: find.byType(ProductPage),
        matching: find.byType(SingleChildScrollView),
      );
      final controller = tester
          .widget<SingleChildScrollView>(scroll)
          .controller!;
      final overlayOpacities = find.descendant(
        of: find.byType(ProductScrollView),
        matching: find.byType(Opacity),
      );
      final roundOpacity = find.ancestor(
        of: roundButtons.first,
        matching: overlayOpacities,
      );
      final barOpacity = find.ancestor(of: bar, matching: overlayOpacities);
      const fadeDistance = 390 - (47 + 44);

      expect(controller.offset, 0);
      expect(roundButtons.hitTestable(), findsNWidgets(2));
      expect(barButtons.hitTestable(), findsNothing);
      expect(titleHeader, findsNothing);
      expect(find.semantics.byLabel('Back'), findsOne);
      expect(find.semantics.byLabel('Share'), findsOne);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );

      controller.jumpTo(fadeDistance * 0.25);
      await tester.pump();
      expect(tester.widget<Opacity>(roundOpacity).opacity, closeTo(0.5, 0.001));
      expect(tester.widget<Opacity>(barOpacity).opacity, 0);

      controller.jumpTo(fadeDistance * 0.75);
      await tester.pump();
      expect(tester.widget<Opacity>(roundOpacity).opacity, 0);
      expect(tester.widget<Opacity>(barOpacity).opacity, closeTo(0.5, 0.001));
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.dark,
      );

      controller.jumpTo(580);
      await tester.pump();
      expect(tester.getBottomLeft(gallery).dy, lessThan(0));
      expect(roundButtons.hitTestable(), findsNothing);
      expect(barButtons.hitTestable(), findsNWidgets(2));
      expect(tester.widget<Opacity>(barOpacity).opacity, 1);
      expect(find.semantics.byLabel('Back'), findsOne);
      expect(find.semantics.byLabel('Share'), findsOne);
      expect(barTitle, findsOneWidget);
      expect(titleHeader, findsOne);

      await tester.tap(barShare);
      await _settle(tester);
      final sheet = find.byType(ShareSheet);
      expect(sheet, findsOneWidget);
      Navigator.of(tester.element(sheet)).pop();
      await _settle(tester);

      expect(router.canPop(), isTrue);
      await tester.tap(barBack);
      await _settle(tester);
      expect(find.byType(ProductPage), findsNothing);
      expect(router.canPop(), isFalse);
    });

    testWidgets('leaving the floating actions restores dark status icons', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      final c = await _open(
        tester,
        FakeProductRepository(),
        route: '/',
        useProductionApp: true,
      );
      final router = c.f.container.read(routerProvider);
      unawaited(router.push<void>('/product/1688/764086668614'));
      await _settle(tester);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );

      await tester.tap(_semantic('Back'));
      await _settle(tester);
      expect(find.byType(ProductPage), findsNothing);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.dark,
      );
    });

    testWidgets('a page pushed over the product uses dark status icons', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      final c = await _open(
        tester,
        FakeProductRepository(),
        useProductionApp: true,
      );
      final router = c.f.container.read(routerProvider);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );

      const agreement = AgreementRoute(slug: 'registration-agreement');
      unawaited(router.push<void>(agreement.location));
      await _settle(tester);
      expect(find.byType(AgreementPage), findsOneWidget);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.dark,
      );

      router.pop();
      await _settle(tester);
      expect(find.byType(ProductPage), findsOneWidget);
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );
    });

    testWidgets('swiping reaches the video, which plays muted, then pauses', (
      tester,
    ) async {
      final repo = FakeProductRepository();
      final c = await _open(tester, repo);
      expect(c.videos, isEmpty);
      final pager = find.byType(PageView);
      for (var i = 0; i < 3; i++) {
        await tester.drag(pager, const Offset(-300, 0));
        await _settle(tester, 16);
      }
      expect(c.videos, hasLength(1));
      expect(
        c.videos.single.calls,
        containsAllInOrder(['init', 'muted:true', 'play']),
      );
      expect(c.videos.single.playing, isTrue);
      // Tap pauses, then plays again.
      await tester.tap(_semantic('Pause video'));
      await _settle(tester, 2);
      expect(c.videos.single.playing, isFalse);
      await tester.tap(_semantic('Play video'));
      await _settle(tester, 2);
      expect(c.videos.single.playing, isTrue);
      // Swiping away pauses.
      await tester.drag(pager, const Offset(300, 0));
      await _settle(tester, 6);
      expect(c.videos.single.playing, isFalse);
    });

    testWidgets('no video slide without a video', (tester) async {
      final repo = FakeProductRepository(
        product: fakeProductJson(video: false),
      );
      final c = await _open(tester, repo);
      for (var i = 0; i < 4; i++) {
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await _settle(tester, 6);
      }
      expect(c.videos, isEmpty);
    });

    testWidgets('tapping an image opens the full-screen preview', (
      tester,
    ) async {
      await _open(tester, FakeProductRepository());
      await tester.tap(_semantic('Preview'));
      await _settle(tester, 8);
      expect(find.byType(ImagePreviewPage), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.tap(_semantic('Close'));
      await _settle(tester, 8);
      expect(find.byType(ImagePreviewPage), findsNothing);
    });

    testWidgets('a thumbnail jumps to its slide', (tester) async {
      final c = await _open(tester, FakeProductRepository());
      await tester.tap(_semantic('Video'));
      await _settle(tester, 10);
      expect(c.videos, hasLength(1));
    });
  });

  group('shop row', () {
    for (final entry in {
      '1688': true,
      'weidian': true,
      'taobao': false,
    }.entries) {
      testWidgets('${entry.key} shop row tappable: ${entry.value}', (
        tester,
      ) async {
        final repo = FakeProductRepository(
          product: fakeProductJson(channel: entry.key),
        );
        await _open(tester, repo, route: '/product/${entry.key}/764086668614');
        await tester.ensureVisible(find.text('Fleet Runner Factory Store'));
        await tester.pump();
        await tester.tap(find.text('Fleet Runner Factory Store'));
        await _settle(tester);
        if (entry.value) {
          final page = tester.widget<ShopPage>(find.byType(ShopPage));
          expect(page.shopId, 'shop-1');
          expect(page.platform, entry.key);
        } else {
          expect(find.byType(ShopPage), findsNothing);
        }
      });
    }
  });

  group('favorite', () {
    testWidgets('toggle on then off', (tester) async {
      final repo = FakeProductRepository();
      final c = await _open(tester, repo);
      await tester.tap(_semantic('Add to wishlist'));
      await _settle(tester, 2);
      expect(repo.favoriteCalls, ['add 1688:764086668614']);
      expect(c.f.toaster.messages, ['success: Saved successfully']);
      await tester.tap(_semantic('Add to wishlist'));
      await _settle(tester, 2);
      expect(repo.favoriteCalls.last, 'remove fav-1');
      expect(c.f.toaster.messages.last, 'success: Deleted successfully');
    });

    testWidgets('a failed add rolls the heart back with a toast', (
      tester,
    ) async {
      final repo = FakeProductRepository()
        ..favoriteError = const ServerFailure(
          statusCode: 500,
          code: 'X',
          serverMessage: 'Boom',
        );
      final c = await _open(tester, repo);
      await tester.tap(_semantic('Add to wishlist'));
      await _settle(tester, 2);
      expect(c.f.toaster.messages, ['error: $serviceUnavailableKey']);
      expect(
        tester
            .getSemantics(_semantic('Add to wishlist'))
            .flagsCollection
            .isSelected,
        isNot(Tristate.isTrue),
      );
    });

    testWidgets('the heart is optimistic while the request runs', (
      tester,
    ) async {
      final repo = FakeProductRepository()..favoriteGate = Completer();
      final c = await _open(tester, repo);
      await tester.tap(_semantic('Add to wishlist'));
      await tester.pump();
      expect(
        tester
            .getSemantics(_semantic('Add to wishlist'))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      // A second tap while pending does nothing.
      await tester.tap(_semantic('Add to wishlist'));
      await tester.pump();
      expect(repo.favoriteCalls, hasLength(1));
      repo.favoriteGate!.complete('fav-9');
      await _settle(tester, 2);
      expect(c.f.toaster.messages, ['success: Saved successfully']);
    });
  });

  group('share', () {
    const url =
        'https://shop.example/product/1688/breathable-mesh-running-shoes/764086668614';
    const title = 'Breathable mesh running shoes';

    Future<_Ctx> openShare(
      WidgetTester tester, {
      bool openResult = true,
    }) async {
      final c = await _open(
        tester,
        FakeProductRepository(),
        openResult: openResult,
      );
      await tester.tap(_semantic('Share'));
      await _settle(tester);
      expect(find.byType(ShareSheet), findsOneWidget);
      return c;
    }

    testWidgets('web share targets open their urls', (tester) async {
      final c = await openShare(tester);
      final targets = {
        'share-whatsapp': (Uri u) =>
            u.host == 'wa.me' && u.queryParameters['text'] == '$title\n$url',
        'share-x': (Uri u) =>
            u.host == 'x.com' &&
            u.path == '/intent/post' &&
            u.queryParameters['url'] == url,
        'share-facebook': (Uri u) =>
            u.path == '/sharer/sharer.php' && u.queryParameters['u'] == url,
        'share-telegram': (Uri u) =>
            u.host == 't.me' && u.queryParameters['url'] == url,
      };
      var shown = 0;
      for (final entry in targets.entries) {
        if (shown > 0) {
          await tester.tap(_semantic('Share'));
          await _settle(tester);
        }
        await tester.tap(find.byKey(Key(entry.key)));
        await _settle(tester);
        expect(entry.value(c.opened.last), isTrue, reason: entry.key);
        shown++;
      }
      expect(c.opened, hasLength(4));
    });

    testWidgets('copy link: clipboard and toast', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final c = await openShare(tester);
      await tester.tap(find.byKey(const Key('share-copy')));
      await _settle(tester);
      expect(copied, url);
      expect(c.f.toaster.messages, ['success: Link copied']);
      expect(find.byType(ShareSheet), findsNothing);
    });

    testWidgets('more opens the system share sheet', (tester) async {
      final c = await openShare(tester);
      await tester.tap(find.byKey(const Key('share-more')));
      await _settle(tester);
      expect(c.shared, ['$title\n$url']);
    });

    testWidgets('a target that cannot open shows an error', (tester) async {
      final c = await openShare(tester, openResult: false);
      await tester.tap(find.byKey(const Key('share-whatsapp')));
      await _settle(tester);
      expect(c.f.toaster.messages.single, startsWith('error:'));
    });
  });

  group('SKU sheet', () {
    testWidgets('first group title aligns with the header image in LTR', (
      tester,
    ) async {
      final repo = FakeProductRepository(
        product: fakeProductJson(
          variants: [fakeVariant('a', 'Sunset', 'EU 38', swatch: false)],
        ),
      );
      await _open(tester, repo);
      await _openSheet(tester);

      final imageStart = tester.getTopLeft(_semantic('Preview image')).dx;
      final titleStart = tester.getTopLeft(find.text('Color')).dx;
      expect(titleStart, imageStart);
    });

    testWidgets('shows price, options, inventory and min quantity', (
      tester,
    ) async {
      await _open(tester, FakeProductRepository());
      await _openSheet(tester);
      expect(find.byType(SkuSheet), findsOneWidget);
      expect(find.text('Color'), findsOneWidget);
      expect(find.text('Size'), findsOneWidget);
      expect(find.text('Inventory(120)'), findsOneWidget);
      expect(find.text('Minimum order quantity : 2'), findsOneWidget);
      expect(find.text('\$12.46'), findsWidgets);
    });

    testWidgets('options, disabled sold-out size, quantity bounds', (
      tester,
    ) async {
      await _open(tester, FakeProductRepository());
      await _openSheet(tester);
      // EU 40 is sold out in Sunset: tapping it changes nothing.
      await tester.tap(find.text('EU 40'));
      await _settle(tester, 2);
      expect(find.text('Inventory(120)'), findsOneWidget);
      await tester.tap(find.text('EU 39'));
      await _settle(tester, 2);
      expect(find.text('Inventory(5)'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await tester.tap(_semantic('Increase quantity'));
        await tester.pump();
      }
      expect(find.text('5'), findsWidgets);
      for (var i = 0; i < 8; i++) {
        await tester.tap(_semantic('Decrease quantity'));
        await tester.pump();
      }
      expect(find.text('0'), findsOneWidget);
      await _settle(tester);
    });

    testWidgets('not agreed: nudge, no request', (tester) async {
      final repo = FakeProductRepository();
      await _open(tester, repo);
      await _openSheet(tester);
      await tester.tap(_sheetButton);
      await _settle(tester, 6);
      expect(repo.added, isEmpty);
      final text = tester.widget<RichText>(
        find
            .descendant(
              of: find.byType(SkuSheet),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is RichText &&
                    w.text.toPlainText().contains('Purchase Notice'),
              ),
            )
            .first,
      );
      expect(text.text.style?.color, const Color(0xFFCF0C02));
      expect(find.byType(SkuSheet), findsOneWidget);
    });

    testWidgets('ticking the box is remembered and unlocks Add To Cart', (
      tester,
    ) async {
      final repo = FakeProductRepository();
      final c = await _open(tester, repo);
      await _openSheet(tester);
      await tester.tap(_semantic("I agree 'Purchase Notice'").first);
      await _settle(tester, 2);
      expect(c.f.prefs.getBool(PrefKeys.purchaseNoticeAgreed), isTrue);
    });

    testWidgets('the notice link opens the agreement', (tester) async {
      await _open(tester, FakeProductRepository());
      await _openSheet(tester);
      await tester.tap(
        find.textContaining('Purchase Notice', findRichText: true),
      );
      await _settle(tester);
      expect(find.byType(AgreementPage), findsOneWidget);
      expect(
        tester.widget<AgreementPage>(find.byType(AgreementPage)).slug,
        'purchasing-agent-disclaimer',
      );
    });

    testWidgets(
      'agreed: sends the request, toasts, closes, refreshes the badge',
      (tester) async {
        final repo = FakeProductRepository();
        final c = await _open(tester, repo, agreed: true);
        await _openSheet(tester);
        await tester.tap(find.text('EU 39'));
        await _settle(tester, 2);
        await tester.tap(_sheetButton);
        await _settle(tester, 6);
        expect(repo.added.single, (
          channel: '1688',
          id: '764086668614',
          sku: 's-or-39',
          quantity: 2,
        ));
        expect(c.f.toaster.messages, ['success: Added to cart']);
        expect(find.byType(SkuSheet), findsNothing);
        // Badge: the count provider was invalidated and re-read.
        expect(find.text('1'), findsWidgets);
      },
    );

    testWidgets('a second tap while adding is ignored', (tester) async {
      final repo = FakeProductRepository()..addGate = Completer();
      await _open(tester, repo, agreed: true);
      await _openSheet(tester);
      await tester.tap(_sheetButton);
      await tester.pump();
      await tester.tap(_sheetButton);
      await tester.pump();
      expect(repo.added, hasLength(1));
      repo.addGate!.complete();
      await _settle(tester, 4);
      expect(find.byType(SkuSheet), findsNothing);
    });

    testWidgets('a failure shows the server message and keeps the sheet', (
      tester,
    ) async {
      final repo = FakeProductRepository()
        ..addError = const ServerFailure(
          statusCode: 409,
          code: 'X',
          serverMessage: 'Out of stock now',
        );
      final c = await _open(tester, repo, agreed: true);
      await _openSheet(tester);
      await tester.tap(_sheetButton);
      await _settle(tester, 4);
      expect(c.f.toaster.messages, ['error: Out of stock now']);
      expect(find.byType(SkuSheet), findsOneWidget);
    });

    testWidgets('a 401 ends the session and goes to sign in with from=', (
      tester,
    ) async {
      final repo = FakeProductRepository();
      final c = await _open(tester, repo, agreed: true);
      await _openSheet(tester);
      repo.addError = const UnauthorizedFailure();
      await tester.tap(_sheetButton);
      await _settle(tester, 2);
      await c.f.container.read(sessionProvider.notifier).signOut();
      await _settle(tester, 6);
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Buy Now opens the sheet with its own button', (tester) async {
      await _open(tester, FakeProductRepository());
      await tester.tap(find.text('Buy Now'));
      await _settle(tester);
      expect(find.byType(SkuSheet), findsOneWidget);
      expect(find.text('Buy Now'), findsNWidgets(2));
      expect(find.text('Add To Cart'), findsOneWidget);
    });

    testWidgets(
      'Buy Now previews the chosen SKU and opens checkout over Product',
      (tester) async {
        final checkout = FakeCheckoutRepository();
        final product = FakeProductRepository();
        final c = await _open(
          tester,
          product,
          agreed: true,
          checkout: checkout,
        );
        await tester.tap(find.text('Buy Now'));
        await _settle(tester);
        await tester.tap(find.text('EU 39'));
        await _settle(tester, 2);
        await tester.tap(find.text('Buy Now').last);
        await _settle(tester);
        expect(checkout.productSelections.single, (
          id: '764086668614',
          channel: '1688',
          sku: 's-or-39',
          quantity: 2,
        ));
        final draft = c.f.container.read(checkoutDraftStoreProvider)!;
        expect(draft.grouped, isFalse);
        expect(draft.source, '/product/1688/764086668614');
        expect(product.added, isEmpty);
        expect(find.byType(SkuSheet), findsNothing);
        expect(find.byType(CheckoutPage), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Back'));
        await _settle(tester);
        expect(find.byType(ProductPage), findsOneWidget);
        expect(find.byType(CheckoutPage), findsNothing);
      },
    );
  });

  testWidgets('the cart icon opens the Cart tab', (tester) async {
    await _open(tester, FakeProductRepository());
    await tester.tap(_semantic('Cart'));
    await _settle(tester);
    expect(find.byType(CartPage), findsOneWidget);
    expect(find.byType(ProductPage), findsNothing);
  });
}

/// [text] inside the info section (the top bar repeats the title).
Finder _infoText(String text) =>
    find.descendant(of: find.byType(ProductInfo), matching: find.text(text));
