import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/auth/login_page.dart';
import 'package:jiyun_app_client/features/categories/categories_page.dart';
import 'package:jiyun_app_client/features/categories/data/product_categories.dart';
import 'package:jiyun_app_client/features/home/widgets/category_grid.dart';
import 'package:jiyun_app_client/features/messages/messages_page.dart';
import 'package:jiyun_app_client/features/search/search_page.dart';
import 'package:jiyun_app_client/features/search/search_image_page.dart';
import 'package:jiyun_app_client/features/search/search_results_page.dart';
import 'package:jiyun_app_client/shared/widgets/category_image.dart';
import 'package:jiyun_app_client/shared/widgets/error_state.dart';
import 'package:jiyun_app_client/shared/widgets/skeleton_box.dart';

import '../../support/home_fakes.dart';
import 'home_test_support.dart';

Future<HomeFixture> _open(WidgetTester tester, {HomeFixture? fixture}) async {
  final f = fixture ?? HomeFixture();
  startAtHome(tester);
  await tester.pumpWidget(await f.app());
  await tester.pumpAndSettle();
  return f;
}

void main() {
  homeTestSetUp();

  testWidgets(
    'header: logo, language and currency pill, bell, search, Shop from',
    (tester) async {
      await _open(tester);

      expect(find.byType(Image), findsWidgets); // brand logo + platform logos
      // Pill: flag, short language, currency (the settlement currency).
      expect(find.text('🇺🇸'), findsWidgets);
      expect(find.text('EN'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      // Display-only search bar.
      expect(find.text('Enter product name/link'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Shop from'), findsOneWidget);
    },
  );

  testWidgets('bell shows the unread count only when there is one', (
    tester,
  ) async {
    await _open(tester, fixture: HomeFixture(unread: 2));
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('no badge without unread messages', (tester) async {
    await _open(tester);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('Our Service lists the six blocks', (tester) async {
    await _open(tester);
    await tester.scrollUntilVisible(
      find.text('Packing & Reinforcement'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Our Service'), findsOneWidget);
    for (final title in [
      'Professional Purchasing',
      'Forwarding Service',
      'Full After-Sales',
      'Storage Service',
      'Free QC & Inspection',
      'Packing & Reinforcement',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(
      find.text('Quality check on arrival, with inspection photos'),
      findsOneWidget,
    );
  });

  group('category grid', () {
    testWidgets('shows the first 9 top-level categories and All', (
      tester,
    ) async {
      await _open(tester);
      for (var i = 1; i <= homeCategoryCount; i++) {
        expect(find.text('Category $i'), findsOneWidget, reason: '$i');
      }
      expect(find.text('Category 10'), findsNothing);
      expect(find.text('Category 12'), findsNothing);
      // The sub-category of the first one is not a grid entry.
      expect(find.text('Category 13'), findsNothing);
      expect(find.text('All'), findsOneWidget);
      // Images fall back to the placeholder (no URL in the fake data).
      expect(find.byType(CategoryImagePlaceholder), findsNWidgets(9));
    });

    testWidgets('shows a skeleton while loading', (tester) async {
      final pending = Completer<List<ProductCategory>>();
      startAtHome(tester);
      final f = HomeFixture(categories: () => pending.future);
      await tester.pumpWidget(await f.app());
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(SkeletonBox), findsNWidgets(20));
      expect(find.text('All'), findsNothing);

      pending.complete(fakeCategories());
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.text('All'), findsOneWidget);
    });

    testWidgets('shows an error with retry', (tester) async {
      var attempts = 0;
      startAtHome(tester);
      final f = HomeFixture(
        categories: () async {
          if (++attempts == 1) throw const NetworkFailure();
          return fakeCategories();
        },
      );
      await tester.pumpWidget(await f.app());
      await tester.pumpAndSettle();

      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('All'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('Category 1'), findsOneWidget);
      expect(attempts, 2);
    });

    testWidgets('no categories still offers All', (tester) async {
      await _open(tester, fixture: HomeFixture(categories: () async => []));
      expect(find.text('All'), findsOneWidget);
      expect(find.byType(CategoryImagePlaceholder), findsNothing);
    });
  });

  group('navigation', () {
    testWidgets('the search bar and the Search button open Search', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Enter product name/link'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsNothing);

      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);
    });

    testWidgets('the camera asks guests to sign in, then opens image search', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Upload image to search'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(SearchImagePage), findsNothing);
      semantics.dispose();
    });

    testWidgets('the camera opens image search for a signed-in customer', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(tester, fixture: HomeFixture(token: 'tok'));
      await tester.tap(find.bySemanticsLabel('Upload image to search'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchImagePage), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('All switches to the Categories tab', (tester) async {
      await _open(tester);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoriesPage), findsOneWidget);
    });

    testWidgets('a category opens a product search with it', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Category 3'));
      await tester.pumpAndSettle();
      final page = tester.widget<SearchResultsPage>(
        find.byType(SearchResultsPage),
      );
      expect(page.keyword, 'keyword 3');
      expect(page.category, 'Category 3');
      expect(page.img, isNull);
    });

    testWidgets('the bell asks guests to sign in first', (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Messages'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(MessagesPage), findsNothing);
      semantics.dispose();
    });

    testWidgets('the bell opens Messages for a signed-in customer', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(tester, fixture: HomeFixture(token: 'tok'));
      await tester.tap(find.bySemanticsLabel('Messages'));
      await tester.pumpAndSettle();
      expect(find.byType(MessagesPage), findsOneWidget);
      semantics.dispose();
    });
  });
}
