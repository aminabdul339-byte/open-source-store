// Checks translations: every key used in lib/ exists in assets/l10n/en.json,
// every other locale has every en.json key with the same placeholders, and
// the files are valid JSON without duplicate keys. Unused en.json keys are
// warnings. Exit code 1 on any error.
//
//   dart run tool/check_l10n.dart [--root <mobile dir>]
//
// Key discovery rules are documented in tool/l10n_tools.dart.
import 'dart:io';

import 'l10n_tools.dart';

void main(List<String> args) {
  final root = resolveRoot(args);
  final scan = scanLib(root);
  final report = checkL10n(
    usages: scan.usages,
    locales: loadLocales(root),
    dynamicCalls: scan.dynamicCalls,
  );
  for (final w in report.warnings) {
    stdout.writeln('warning: $w');
  }
  for (final e in report.errors) {
    stderr.writeln('error: $e');
  }
  stdout.writeln(
    'l10n: ${scan.usages.map((u) => u.key).toSet().length} keys used, '
    '${report.errors.length} errors, ${report.warnings.length} warnings',
  );
  if (report.errors.isNotEmpty) exit(1);
}
