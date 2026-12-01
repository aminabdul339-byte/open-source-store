import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/l10n/locale_provider.dart';

part 'product_categories.g.dart';

/// A product category from `GET /api/products/categories`.
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.parentId,
    required this.name,
    required this.keyword,
    this.imageUrl,
  });

  final String id;

  /// Null for a top-level category.
  final String? parentId;

  /// Name in the requested language (server fallback: default language, then
  /// English).
  final String name;

  /// Search term the API provides for product search.
  final String keyword;

  /// Admin-set image URL; null when the icon is empty or a built-in icon name
  /// (the website draws those with its own icon set; the app shows the
  /// placeholder).
  final String? imageUrl;

  bool get isTopLevel => parentId == null;
}

/// Top-level categories in API order (`sortOrder`, then id).
List<ProductCategory> topLevelCategories(List<ProductCategory> all) => [
  for (final category in all)
    if (category.isTopLevel) category,
];

/// All visible categories, every level, in one call. Refetches when the app
/// language changes. A failure is shown by the screen with its own retry.
@Riverpod(keepAlive: true, retry: noRetry)
Future<List<ProductCategory>> productCategories(Ref ref) async {
  final locale = ref.watch(contentLocaleProvider);
  final response = await guardApi(
    () => ref.read(apiProvider).products.listProductCategories(locale: locale),
  );
  return [
    for (final item in response.data.items)
      ProductCategory(
        id: item.id,
        parentId: item.parentId,
        name: item.name,
        keyword: item.keyword,
        imageUrl: _imageUrl(item.icon?.type.toJson(), item.icon?.value),
      ),
  ];
}

String? _imageUrl(String? type, String? value) {
  if (type != 'url' || value == null) return null;
  final uri = Uri.tryParse(value.trim());
  final ok = uri != null && uri.hasAuthority && uri.scheme.startsWith('http');
  return ok ? uri.toString() : null;
}
