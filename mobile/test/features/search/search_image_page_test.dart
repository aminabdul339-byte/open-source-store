import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/home/home_page.dart';
import 'package:jiyun_app_client/features/search/data/search_image.dart';
import 'package:jiyun_app_client/features/search/search_image_page.dart';
import 'package:jiyun_app_client/features/search/search_results_page.dart';

import '../home/home_test_support.dart';
import 'search_test_support.dart';

Future<SearchFixture> _open(WidgetTester tester) async {
  final f = SearchFixture(route: '/search/image', token: 'tok');
  await tester.pumpWidget(await f.app(tester));
  await tester.pumpAndSettle();
  return f;
}

/// Past the upload and the route change; the results then show a skeleton
/// (which animates forever), so no `pumpAndSettle`.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  homeTestSetUp();

  testWidgets('asks camera or gallery first', (tester) async {
    await _open(tester);
    expect(find.byType(SearchImagePage), findsOneWidget);
    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
  });

  testWidgets('dismissing the chooser returns to the previous screen', (
    tester,
  ) async {
    final f = await _open(tester);
    await tester.tapAt(const Offset(195, 60)); // the scrim
    await tester.pumpAndSettle();
    expect(find.byType(SearchImagePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    expect(f.picker.picked, isEmpty);
    expect(f.toaster.messages, isEmpty);
  });

  testWidgets('gallery: compresses, uploads, then shows image results', (
    tester,
  ) async {
    final f = await _open(tester);
    f.compressor.sizes = [321];
    await tester.tap(find.text('Choose from gallery'));
    await _settle(tester);

    expect(f.picker.picked, [SearchImageSource.gallery]);
    expect(f.repository.uploads.single, hasLength(321));
    final page = tester.widget<SearchResultsPage>(
      find.byType(SearchResultsPage),
    );
    expect(page.img, 'tmp_up_1');
    expect(page.keyword, isNull);
    // The upload page is replaced by the results.
    expect(find.byType(SearchImagePage), findsNothing);
    expect(f.repository.requests.first.query.img, 'tmp_up_1');
    expect(f.toaster.messages, isEmpty);
  });

  testWidgets('camera uses the camera source', (tester) async {
    final f = await _open(tester);
    await tester.tap(find.text('Take photo'));
    await _settle(tester);
    expect(f.picker.picked, [SearchImageSource.camera]);
    expect(find.byType(SearchResultsPage), findsOneWidget);
  });

  testWidgets('cancelling the picker goes back without a toast', (
    tester,
  ) async {
    final f = await _open(tester);
    f.picker.path = null;
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchImagePage), findsNothing);
    expect(f.repository.uploads, isEmpty);
    expect(f.toaster.messages, isEmpty);
  });

  testWidgets('a denied camera explains how to allow it', (tester) async {
    final f = await _open(tester);
    f.picker.error = const SearchImageCameraDenied();
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(f.toaster.messages, [
      'error: Allow camera access in Settings to take a photo',
    ]);
    expect(find.byType(SearchImagePage), findsNothing);
  });

  testWidgets('a failed upload toasts and goes back', (tester) async {
    final f = await _open(tester);
    f.repository.uploadError = const NetworkFailure();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(f.toaster.messages, [
      'error: Image upload failed, please try again',
    ]);
    expect(find.byType(SearchImagePage), findsNothing);
    expect(find.byType(SearchResultsPage), findsNothing);
  });

  testWidgets('an image too large for the server fails clearly', (
    tester,
  ) async {
    final f = await _open(tester);
    f.compressor.sizes = [10 * 1024 * 1024];
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(f.repository.uploads, isEmpty);
    expect(f.toaster.messages, [
      'error: Image upload failed, please try again',
    ]);
  });

  testWidgets('a picker error is a failed upload, not a crash', (tester) async {
    final f = await _open(tester);
    f.picker.error = PlatformException(code: 'no_available_camera');
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(f.toaster.messages, [
      'error: Image upload failed, please try again',
    ]);
  });

  testWidgets('an expired session (401) leaves it to the sign-in gate', (
    tester,
  ) async {
    final f = await _open(tester);
    f.repository.uploadError = const UnauthorizedFailure();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(f.toaster.messages, isEmpty);
  });
}
