// Run from mobile/: fvm dart run tool/sync_agreements.dart
import 'dart:convert';
import 'dart:io';

void main() {
  final source = Directory('../src/content/blog');
  final destination = Directory('assets/agreements')..createSync();
  // Only the agreements the app links to (Register, Checkout, SKU sheet);
  // the site's other blog posts are reached from its footer, which the app
  // does not have.
  const slugs = [
    'prohibited-items',
    'purchasing-agent-disclaimer',
    'registration-agreement',
    'user-statement',
  ];

  // The site's server module lists the bundled posts (`getBlogPost`).
  final server = File('../src/lib/server/blog.ts').readAsStringSync();
  final siteSlugs = RegExp(r'import \w+ from "@/content/blog/([^"]+)\.json";')
      .allMatches(server)
      .map((match) => match[1]!)
      .toSet();
  final files = <String, File>{
    for (final slug in slugs) '$slug.json': File('${source.path}/$slug.json'),
  };
  for (final MapEntry(key: name, value: file) in files.entries) {
    if (!siteSlugs.contains(name.replaceAll('.json', '')) ||
        !file.existsSync()) {
      throw StateError('$name is not one of the site\'s blog posts.');
    }
  }

  // Articles may reference site images; copy any that appear.
  final images = <String>{};
  final imagePath = RegExp(r'/assets/[\w./-]+\.(?:png|jpe?g|webp|gif|svg)');
  for (final file in files.values) {
    images.addAll(
      imagePath.allMatches(file.readAsStringSync()).map((m) => m[0]!),
    );
  }
  if (images.isNotEmpty) {
    throw StateError(
      'Articles reference images ($images); extend this script to copy them.',
    );
  }

  for (final entry in files.entries) {
    entry.value.copySync('${destination.path}/${entry.key}');
  }
  const index = 'article_order.json';
  File('${destination.path}/$index')
      .writeAsStringSync('${jsonEncode(slugs)}\n');
  final keep = {...files.keys, index};
  for (final file in destination.listSync().whereType<File>()) {
    if (!keep.contains(file.uri.pathSegments.last)) file.deleteSync();
  }
  final bytes = destination.listSync().whereType<File>().fold(
    0,
    (sum, file) => sum + file.lengthSync(),
  );
  stdout.writeln(
    'Synced ${slugs.length} agreements, ${images.length} images, $bytes bytes.',
  );
}
