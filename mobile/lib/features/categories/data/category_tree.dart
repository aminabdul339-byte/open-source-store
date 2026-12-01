import 'product_categories.dart';

/// A category with its direct children, in API order.
class CategoryNode {
  const CategoryNode(this.category, this.children);

  final ProductCategory category;
  final List<CategoryNode> children;

  /// What the Categories tab shows under a second-level heading: its
  /// third-level categories, or the category itself when it has none (the
  /// website's `level3List.length > 0 ? level3List : [level2]`).
  List<ProductCategory> get tiles => children.isEmpty
      ? [category]
      : [for (final child in children) child.category];
}

/// Builds the top-level nodes with their children (the website's
/// `buildCategoryTree`). A category whose parent is not in [all] is dropped.
List<CategoryNode> buildCategoryTree(List<ProductCategory> all) {
  final children = <String, List<ProductCategory>>{};
  for (final category in all) {
    final parent = category.parentId;
    if (parent != null) (children[parent] ??= []).add(category);
  }
  CategoryNode node(ProductCategory category, int depth) => CategoryNode(
    category,
    depth >= 2
        ? const []
        : [
            for (final child
                in children[category.id] ?? const <ProductCategory>[])
              node(child, depth + 1),
          ],
  );
  return [for (final category in topLevelCategories(all)) node(category, 0)];
}
