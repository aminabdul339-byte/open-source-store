import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/shared/widgets/category_image.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets('no image: the grey circle with the neutral glyph', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const Center(child: CategoryImage(url: null))),
    );
    expect(find.byType(CategoryImagePlaceholder), findsOneWidget);
    final box = tester.getSize(find.byType(CategoryImage));
    expect(box, const Size(50, 50));
    expect(find.byType(ClipOval), findsOneWidget);
  });

  testWidgets('an empty URL is the same as no image', (tester) async {
    await tester.pumpWidget(
      testApp(const Center(child: CategoryImage(url: ''))),
    );
    expect(find.byType(CategoryImagePlaceholder), findsOneWidget);
  });

  testWidgets('the placeholder stays while the image is loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const Center(
          child: CategoryImage(url: 'https://img.example/a.jpg', size: 60),
        ),
      ),
    );
    expect(find.byType(CategoryImagePlaceholder), findsOneWidget);
    expect(tester.getSize(find.byType(CategoryImage)), const Size(60, 60));
  });
}
