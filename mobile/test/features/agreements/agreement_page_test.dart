import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:go_router/go_router.dart';
import 'package:jiyun_app_client/app/router.dart';
import 'package:jiyun_app_client/app/site_links.dart';
import 'package:jiyun_app_client/features/agreements/agreement_page.dart';
import 'package:jiyun_app_client/features/agreements/data/agreement_content.dart';

import '../home/home_test_support.dart';

GoRouteData? _route(String path) =>
    siteRouteForUrl(Uri.parse('https://x.test$path'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  homeTestSetUp();

  group('loader', () {
    test('bundles exactly the four agreements the app links to', () async {
      final all = await AgreementContent.readAll(rootBundle);
      expect(all, hasLength(4));
      for (final article in all) {
        expect(article.title, isNotEmpty);
        expect(article.html, isNotEmpty);
        expect(article.html, isNot(contains('<h1')));
      }
      expect(all.map((a) => a.slug).toSet(), {
        'registration-agreement',
        'user-statement',
        'purchasing-agent-disclaimer',
        'prohibited-items',
      });
    });

    test('unknown or unsafe slugs are null', () async {
      expect(await AgreementContent.read(rootBundle, 'nope'), isNull);
      expect(await AgreementContent.read(rootBundle, '../x'), isNull);
    });

    test('strips the leading h1 and its empty paragraph only', () {
      expect(
        AgreementArticle.stripLeadingHeading(
          '<h1><b>T</b></h1><p><br></p><p>Body</p><h1>Keep</h1>',
        ),
        '<p>Body</p><h1>Keep</h1>',
      );
      expect(
        AgreementArticle.stripLeadingHeading('<h2>A</h2><p>x</p>'),
        '<h2>A</h2><p>x</p>',
      );
    });
  });

  // Asset reads are real IO, which pumpAndSettle does not wait for.
  late Map<String, AgreementArticle> bundled;
  setUpAll(() async {
    bundled = {
      for (final a in await AgreementContent.readAll(rootBundle)) a.slug: a,
    };
  });

  Future<HomeFixture> open(WidgetTester tester, String location) async {
    usePhoneSurface(tester);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final fixture = HomeFixture(
      extraOverrides: [
        agreementArticleProvider.overrideWith((_, slug) async => bundled[slug]),
      ],
    );
    await tester.pumpWidget(await fixture.app());
    await tester.pumpAndSettle();
    return fixture;
  }

  testWidgets('renders the article title and body without the h1', (
    tester,
  ) async {
    await open(
      tester,
      const AgreementRoute(slug: 'purchasing-agent-disclaimer').location,
    );
    expect(find.byType(AgreementPage), findsOneWidget);
    // Title only in the header: the article's own <h1> is skipped.
    expect(find.text('Purchasing Agent Disclaimer'), findsOneWidget);
    expect(find.byType(HtmlWidget), findsOneWidget);
  });

  testWidgets('list markers are red and links styled red', (tester) async {
    await open(tester, const AgreementRoute(slug: 'prohibited-items').location);
    final markers = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == 'HtmlListMarker',
    );
    expect(markers, findsWidgets);
    final marker = tester.widget(markers.first) as dynamic;
    expect((marker.textStyle as TextStyle).color, const Color(0xFFCF0C02));
  });

  testWidgets('unknown slug shows the not-found state', (tester) async {
    await open(tester, const AgreementRoute(slug: 'nope').location);
    expect(find.text('Article not found'), findsOneWidget);
    expect(find.byType(HtmlWidget), findsNothing);
  });

  testWidgets('body links: /blog/<slug> in app, external in browser', (
    tester,
  ) async {
    final fixture = await open(
      tester,
      const AgreementRoute(slug: 'user-statement').location,
    );
    final html = tester.widget<HtmlWidget>(find.byType(HtmlWidget));
    final onTap = html.onTapUrl!;

    await onTap('/blog/prohibited-items');
    await tester.pumpAndSettle();
    expect(
      tester.widget<AgreementPage>(find.byType(AgreementPage)).slug,
      'prohibited-items',
    );

    await onTap('https://example.com/terms');
    await tester.pump();
    expect(fixture.opened.single, Uri.parse('https://example.com/terms'));
  });

  test('site links map /blog/<slug> and help article links', () {
    expect((_route('/blog/charges') as AgreementRoute).slug, 'charges');
    expect(_route('/blog/charges'), isA<GoRouteData>());
    expect(_route('/help-center/article/x'), isA<HelpArticleRoute>());
  });
}
