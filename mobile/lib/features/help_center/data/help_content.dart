import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _directory = 'assets/help_center';
const _siteAssetPrefix = '/assets/help-center/';

final helpContentProvider = FutureProvider<HelpContent>(
  (_) => HelpContent.load(rootBundle),
);

class HelpCategory {
  const HelpCategory({
    required this.id,
    required this.name,
    required this.description,
    required this.iconAsset,
  });

  factory HelpCategory.fromJson(Map<String, dynamic> json) => HelpCategory(
    id: json['id'] as int,
    name: json['name'] as String,
    description: json['description'] as String,
    iconAsset: (json['icon'] as String).replaceFirst(
      _siteAssetPrefix,
      '$_directory/',
    ),
  );

  final int id;
  final String name;
  final String description;
  final String iconAsset;
}

class HelpArticle {
  const HelpArticle({
    required this.id,
    required this.slug,
    required this.title,
    required this.categoryId,
    required this.curated,
    required this.html,
  });

  factory HelpArticle.fromJson(Map<String, dynamic> json) => HelpArticle(
    id: json['id'] as int,
    slug: json['slug'] as String,
    title: json['title'] as String,
    categoryId: json['category_id'] as int,
    curated: json['curated'] as bool,
    html: (json['content'] as String).replaceAllMapped(
      RegExp(
        '(<img\\b[^>]*?\\ssrc=["\'])$_siteAssetPrefix',
        caseSensitive: false,
      ),
      (match) => '${match[1]}asset:$_directory/',
    ),
  );

  final int id;
  final String slug;
  final String title;
  final int categoryId;
  final bool curated;
  final String html;

  // The canvas removes leading emoji from lists and retains them in the article.
  String get listTitle => title.replaceFirst(RegExp(r'^[^A-Za-z0-9]+'), '');
}

class HelpContent {
  HelpContent({
    required Iterable<HelpCategory> categories,
    required Iterable<HelpArticle> articles,
  }) : categories = Map.unmodifiable({
         for (final category in categories) category.id: category,
       }),
       articles = List.unmodifiable(articles);

  static Future<HelpContent> load(AssetBundle bundle) async {
    Future<dynamic> read(String file) async =>
        jsonDecode(await bundle.loadString('$_directory/$file'));

    final order = await read('article_order.json') as List<dynamic>;
    final categories = await read('categories.json') as List<dynamic>;
    final articles = await Future.wait([
      for (final file in order.cast<String>())
        read(file)
            .then((json) => HelpArticle.fromJson(json as Map<String, dynamic>)),
    ]);
    return HelpContent(
      categories: categories.cast<Map<String, dynamic>>().map(
        HelpCategory.fromJson,
      ),
      articles: articles,
    );
  }

  final Map<int, HelpCategory> categories;
  final List<HelpArticle> articles;

  Iterable<HelpArticle> get popular =>
      articles.where((article) => article.curated);

  HelpArticle? articleBySlug(String slug) =>
      articles.where((article) => article.slug == slug).firstOrNull;

  HelpArticle? articleById(String? id) =>
      articles.where((article) => article.id.toString() == id).firstOrNull;

  List<HelpArticle> search(String keyword, {String? categoryId}) {
    final query = keyword.trim().toLowerCase();
    return [
      for (final article in articles)
        if ((categoryId == null ||
                categoryId.isEmpty ||
                article.categoryId.toString() == categoryId) &&
            article.title.toLowerCase().contains(query))
          article,
    ];
  }
}
