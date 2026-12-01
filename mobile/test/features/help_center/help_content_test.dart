import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/help_center/data/help_content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late HelpContent content;
  setUpAll(() async => content = await HelpContent.load(rootBundle));

  test(
    'loads all bundled articles in site order with valid categories and images',
    () async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final files = manifest.listAssets().where(
        (asset) => asset.startsWith('assets/help_center/'),
      );
      final articleFiles =
          files
              .where((asset) => asset.endsWith('.json'))
              .map((asset) => asset.split('/').last)
              .toSet()
            ..removeAll(['article_order.json', 'categories.json']);
      expect(
        content.articles.map((article) => '${article.slug}.json').toSet(),
        articleFiles,
      );
      expect(content.categories, hasLength(7));
      expect(content.articles, hasLength(10));
      expect(content.popular.map((article) => article.id), [
        7796,
        7405,
        7404,
        7817,
        7402,
      ]);

      final images = <String>{};
      for (final category in content.categories.values) {
        images.add(category.iconAsset);
      }
      for (final article in content.articles) {
        expect(content.categories, contains(article.categoryId));
        expect(article.html, isNotEmpty);
        expect(article.html, isNot(contains('/assets/help-center/')));
        images.addAll(
          RegExp('src="asset:([^"]+)"')
              .allMatches(article.html)
              .map((match) => match[1]!),
        );
      }
      expect(images, hasLength(22));
      expect(
        images,
        unorderedEquals(files.where((asset) => asset.endsWith('.png'))),
      );
      for (final path in images) {
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      }
    },
  );

  test('matches a trimmed case-insensitive substring in the title only', () {
    expect(content.search('   FeE  ').map((article) => article.id), [
      7404,
      7403,
    ]);
    expect(content.search('Service fee'), isEmpty);
    expect(
      content.search('fee', categoryId: '1139').map((article) => article.id),
      [7403],
    );
    expect(
      content.search('', categoryId: '1139').map((article) => article.id),
      [7402, 7403],
    );
    expect(content.search('', categoryId: '000'), isEmpty);
  });
}
