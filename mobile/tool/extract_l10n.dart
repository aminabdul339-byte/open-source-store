// Adds keys used in lib/ but missing from assets/l10n/en.json (value = key,
// appended in code order, existing order untouched) and lists, per locale,
// the keys that still need a translation. It never writes translations into
// the other locales.
//
//   dart run tool/extract_l10n.dart [--root <mobile dir>] [--dry-run]
import 'dart:io';

import 'l10n_tools.dart';

void main(List<String> args) {
  final root = resolveRoot(args);
  final dryRun = args.contains('--dry-run');
  final scan = scanLib(root);
  final locales = loadLocales(root);
  final en = locales['en'];
  if (en == null) {
    stderr.writeln('assets/l10n/en.json not found');
    exit(1);
  }
  final merged = Map<String, String>.of(en.entries);
  final added = <String>[];
  for (final u in scan.usages) {
    if (!merged.containsKey(u.key)) {
      merged[u.key] = u.key;
      added.add(u.key);
    }
  }
  if (added.isEmpty) {
    stdout.writeln('en.json already has every key used in lib/');
  } else {
    stdout.writeln(
      '${dryRun ? 'would add' : 'added'} ${added.length} key(s) to en.json:',
    );
    for (final k in added) {
      stdout.writeln('  + $k');
    }
    if (!dryRun) {
      File('${root.path}/assets/l10n/en.json')
          .writeAsStringSync(encodeFlatJson(merged));
    }
  }
  final names = locales.keys.where((k) => k != 'en').toList()..sort();
  var total = 0;
  for (final name in names) {
    final missing = merged.keys
        .where((k) => !locales[name]!.entries.containsKey(k))
        .toList();
    if (missing.isEmpty) continue;
    total += missing.length;
    stdout.writeln('$name.json needs ${missing.length} translation(s):');
    for (final k in missing) {
      stdout.writeln('  - $k');
    }
  }
  if (total == 0) stdout.writeln('every locale is complete');
}
