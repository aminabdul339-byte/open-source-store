import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _directory = 'assets/agreements';

/// The bundled website article for [slug] (`src/content/blog/<slug>.json`),
/// or null when there is none.
final agreementArticleProvider =
    FutureProvider.family<AgreementArticle?, String>(
      (_, slug) => AgreementContent.read(rootBundle, slug),
    );

class AgreementArticle {
  const AgreementArticle({
    required this.slug,
    required this.title,
    required this.html,
  });

  factory AgreementArticle.fromJson(Map<String, dynamic> json) =>
      AgreementArticle(
        slug: json['slug'] as String,
        title: json['title'] as String,
        html: stripLeadingHeading(json['content'] as String),
      );

  final String slug;
  final String title;

  /// The article body without its own leading `<h1>`: the page header
  /// already shows the title.
  final String html;

  /// Drops a leading `<h1>` and the empty paragraph that follows it.
  static String stripLeadingHeading(String html) => html.replaceFirst(
    RegExp(
      r'^\s*<h1\b[^>]*>[\s\S]*?</h1>\s*(?:<p>\s*<br\s*/?>\s*</p>\s*)?',
      caseSensitive: false,
    ),
    '',
  );
}

class AgreementContent {
  const AgreementContent._();

  /// Every bundled slug, in the order of `article_order.json`.
  static Future<List<String>> slugs(AssetBundle bundle) async {
    final order = jsonDecode(
      await bundle.loadString('$_directory/article_order.json'),
    );
    return (order as List<dynamic>).cast<String>();
  }

  static Future<AgreementArticle?> read(AssetBundle bundle, String slug) async {
    if (!RegExp(r'^[a-z0-9-]+$').hasMatch(slug)) return null;
    if (!(await slugs(bundle)).contains(slug)) return null;
    final json = jsonDecode(await bundle.loadString('$_directory/$slug.json'));
    return AgreementArticle.fromJson(json as Map<String, dynamic>);
  }

  static Future<List<AgreementArticle>> readAll(AssetBundle bundle) async => [
    for (final slug in await slugs(bundle)) (await read(bundle, slug))!,
  ];
}
