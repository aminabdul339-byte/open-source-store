import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/platform_logo.dart';
import 'package:jiyun_app_client/shared/widgets/primary_button.dart';
import 'package:jiyun_app_client/shared/widgets/secondary_button.dart';

import '../../support/test_app.dart';

void main() {
  group('EmptyState', () {
    testWidgets('shows caption and runs the action', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: EmptyState(
              illustration: EmptyIllustration.cart,
              caption: 'Your cart is empty!',
              actionLabel: 'START SHOPPING',
              onAction: () => taps++,
              style: EmptyStateStyle.cart,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your cart is empty!'), findsOneWidget);
      await tester.tap(find.text('START SHOPPING'));
      expect(taps, 1);
    });

    testWidgets('has no action button without a callback', (tester) async {
      await tester.pumpWidget(
        testApp(
          const Scaffold(
            body: EmptyState(
              illustration: EmptyIllustration.addresses,
              caption: 'No saved addresses',
            ),
          ),
        ),
      );
      expect(find.byType(PrimaryButton), findsNothing);
    });

    testWidgets('every illustration parses without warnings or errors', (
      tester,
    ) async {
      final printed = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) {
        if (message != null) printed.add(message);
      };

      try {
        for (final illustration in EmptyIllustration.values) {
          await tester.pumpWidget(
            testApp(
              Scaffold(
                body: EmptyState(illustration: illustration, caption: 'x'),
              ),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          expect(
            find.byType(SvgPicture),
            findsOneWidget,
            reason: '$illustration',
          );
          expect(tester.takeException(), isNull, reason: '$illustration');
        }
      } finally {
        debugPrint = original;
      }
      expect(printed, isEmpty);
    });
  });

  group('ErrorState', () {
    testWidgets('full state centres its illustration, copy and retry action', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var retries = 0;
      await tester.pumpWidget(
        testApp(Scaffold(body: ErrorState(onRetry: () => retries++))),
      );
      await tester.pumpAndSettle();
      final illustration = find.byType(SvgPicture);
      final title = find.text('Something went wrong');
      final message = find.text(serviceUnavailableKey);
      final retry = find.bySemanticsLabel('Try again');
      expect(illustration, findsOneWidget);
      expect(title, findsOneWidget);
      expect(message, findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      final bounds = tester.getRect(find.byType(ErrorState));
      for (final element in [illustration, title, message, retry]) {
        expect(tester.getCenter(element).dx, closeTo(bounds.center.dx, 0.1));
      }
      final contentTop = tester.getTopLeft(illustration).dy;
      final contentBottom = tester.getBottomLeft(retry).dy;
      expect((contentTop + contentBottom) / 2, closeTo(bounds.center.dy, 0.1));
      await tester.tap(retry);
      expect(retries, 1);
      semantics.dispose();
    });

    testWidgets('compact state keeps the business message and retry', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: ErrorState(
              compact: true,
              failure: const ServerFailure(
                statusCode: 422,
                code: 'X',
                serverMessage: 'Server says no',
              ),
              onRetry: () => retries++,
            ),
          ),
        ),
      );
      expect(find.byType(SvgPicture), findsNothing);
      expect(find.text('Something went wrong'), findsNothing);
      expect(find.text('Server says no'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retries, 1);
      await tester.pump();
      final spinner = find.byType(CircularProgressIndicator);
      expect(spinner, findsOneWidget);
      expect(
        find.ancestor(
          of: spinner,
          matching: find.byWidgetPredicate(
            (widget) => widget is Opacity && widget.opacity == 0.5,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('retry spins until a new failure arrives', (tester) async {
      var retries = 0;
      const first = ServerFailure(statusCode: 502, code: 'A');
      const second = ServerFailure(statusCode: 502, code: 'B');
      Widget page(ApiFailure failure) => testApp(
        Scaffold(
          body: ErrorState(failure: failure, onRetry: () => retries++),
        ),
      );
      await tester.pumpWidget(page(first));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(retries, 1);
      PrimaryButton button() =>
          tester.widget<PrimaryButton>(find.byType(PrimaryButton));
      expect(button().loading, isTrue);

      // A refresh rebuilds with the same failure: still spinning, and a
      // second tap is ignored.
      await tester.pumpWidget(page(first));
      await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
      await tester.pump();
      expect(retries, 1);
      expect(button().loading, isTrue);

      // The retry answered with a new failure: the spinner stays for the
      // minimum time, then the button is back.
      await tester.pumpWidget(page(second));
      expect(button().loading, isTrue);
      await tester.pump(const Duration(milliseconds: 600));
      expect(button().loading, isFalse);
    });

    testWidgets('a 502 shows customer copy without the supplier name', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: ErrorState(
              failure: const ServerFailure(
                statusCode: 502,
                code: 'HIOBUY_REQUEST_FAILED',
                serverMessage: 'HioBuy could not complete this request.',
              ),
              onRetry: () {},
            ),
          ),
        ),
      );
      expect(find.text(serviceUnavailableKey), findsOneWidget);
      expect(find.textContaining('HioBuy'), findsNothing);
    });

    testWidgets('offline failures have a network title and illustration', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: ErrorState(failure: const TimeoutFailure(), onRetry: () {}),
          ),
        ),
      );
      expect(find.text('Network error'), findsOneWidget);
      expect(
        find.text('The request timed out, please try again'),
        findsOneWidget,
      );
      final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect(
        (svg.bytesLoader as SvgAssetLoader).assetName,
        'assets/empty/network.svg',
      );
    });
  });

  group('buttons', () {
    testWidgets(
      'PrimaryButton: loading uses the disabled fill and ignores taps',
      (tester) async {
        final semantics = tester.ensureSemantics();
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            Scaffold(
              body: Column(
                children: [
                  PrimaryButton(label: 'Enabled', onPressed: () => taps++),
                  const PrimaryButton(label: 'Disabled', onPressed: null),
                  PrimaryButton(
                    label: 'Busy',
                    onPressed: () => taps += 10,
                    loading: true,
                  ),
                ],
              ),
            ),
            disableAnimations: true,
          ),
        );
        Color? fill(String label) => tester
            .widget<Material>(
              find.descendant(
                of: find.widgetWithText(PrimaryButton, label),
                matching: find.byType(Material),
              ),
            )
            .color;
        expect(fill('Enabled'), AppColors.primary);
        expect(fill('Disabled'), AppColors.primaryDisabled);
        expect(fill('Busy'), AppColors.primaryDisabled);
        final spinner = find.byType(CircularProgressIndicator);
        expect(spinner, findsOneWidget);
        expect(
          tester.widget<CircularProgressIndicator>(spinner).color,
          AppColors.onPrimary,
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Busy')),
          matchesSemantics(
            label: 'Busy',
            isButton: true,
            hasEnabledState: true,
          ),
        );
        await tester.tap(find.text('Enabled'));
        await tester.tap(find.text('Disabled'));
        await tester.tap(spinner);
        expect(taps, 1);
        // The label is hidden, but still sizes the button.
        final busyLabel = tester.widget<Visibility>(
          find.ancestor(
            of: find.text('Busy'),
            matching: find.byType(Visibility),
          ),
        );
        expect(busyLabel.visible, isFalse);
        semantics.dispose();
      },
    );

    testWidgets('PrimaryButton keeps its width while loading', (tester) async {
      Widget button({required bool loading}) => testApp(
        Scaffold(
          body: Center(
            child: PrimaryButton(
              label: 'Submit Order',
              onPressed: () {},
              loading: loading,
              expand: false,
            ),
          ),
        ),
        disableAnimations: true,
      );
      await tester.pumpWidget(button(loading: false));
      final idle = tester.getSize(find.byType(PrimaryButton));
      await tester.pumpWidget(button(loading: true));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(PrimaryButton)), idle);
    });

    testWidgets('SecondaryButton runs its callback', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: SecondaryButton(label: 'Cancel', onPressed: () => taps++),
          ),
        ),
      );
      await tester.tap(find.text('Cancel'));
      expect(taps, 1);
    });
  });

  testWidgets('PlatformLogo uses the png for known platforms only', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const Scaffold(
          body: Column(
            children: [
              PlatformLogo(platform: 'taobao'),
              PlatformLogo(platform: 'WeiDian'),
              PlatformLogo(platform: '1688'),
              PlatformLogo(platform: 'other'),
              PlatformLogo(platform: null),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNWidgets(3));
    expect(find.byType(SvgPicture), findsNWidgets(2));
  });
}
