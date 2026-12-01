import 'package:flutter_test/flutter_test.dart';

import '../../tool/l10n_tools.dart';

List<String> keys(String src) =>
    scanSource(src, 'a.dart').usages.map((u) => u.key).toList();

void main() {
  group('scanSource', () {
    test('finds literals before .tr() and .plural()', () {
      expect(
        keys("""
final a = 'Home'.tr();
final b = "Don't have an account?".tr();
final c = 'Cart, {count} items'.tr(namedArgs: {'count': '1'});
final d = 'items'.plural(3);
"""),
        ['Home', "Don't have an account?", 'Cart, {count} items', 'items'],
      );
    });

    test('handles a key split from .tr() by a newline, with line numbers', () {
      final r = scanSource("final a = 'Long key'\n    .tr();", 'a.dart');
      expect(r.usages.single.key, 'Long key');
      expect(r.usages.single.line, 1);
    });

    test('joins adjacent literals and decodes escapes', () {
      expect(keys(r"""final a = ('One ' 'two ’ \'x\'').tr();"""), [
        'One two ’ \'x\'',
      ]);
    });

    test('collects every literal of a parenthesised conditional', () {
      expect(keys("final a = (hidden ? 'Show' : 'Hide').tr();"), [
        'Show',
        'Hide',
      ]);
    });

    test('finds tr() nested inside an interpolation', () {
      expect(keys(r"""final a = ' ${'and'.tr()} ';"""), ['and']);
    });

    test('ignores keys in comments and plain strings', () {
      expect(keys("// 'Nope'.tr()\nfinal a = \"'Nope'.tr()\";"), isEmpty);
    });

    test('finds top level tr() calls', () {
      expect(keys("final a = tr('Hello'); final b = plural('n', 2);"), [
        'Hello',
        'n',
      ]);
    });

    test('reports non-literal receivers unless annotated', () {
      final bare = scanSource('final a = key.tr();', 'a.dart');
      expect(bare.dynamicCalls, hasLength(1));
      expect(bare.dynamicCalls.single.line, 1);

      final annotated = scanSource(
        '// l10n-keys: "A", "It\'s \\"B\\""\nfinal a = key.tr();',
        'a.dart',
      );
      expect(annotated.dynamicCalls, isEmpty);
      expect(annotated.usages.map((u) => u.key), ['A', 'It\'s "B"']);
    });

    test('interpolated keys are dynamic, method results are dynamic', () {
      expect(
        scanSource(r"final a = 'x $y'.tr();", 'a.dart').dynamicCalls,
        hasLength(1),
      );
      expect(
        scanSource("final a = names('x').tr();", 'a.dart').dynamicCalls,
        hasLength(1),
      );
    });
  });

  group('parseFlatJson', () {
    test('parses entries in order and detects duplicates', () {
      final j = parseFlatJson('{"b": "1", "a": "2", "b": "3"}');
      expect(j.entries.keys, ['b', 'a']);
      expect(j.duplicates, ['b']);
      expect(j.errors, isEmpty);
    });

    test('reports invalid JSON and non-string values', () {
      expect(parseFlatJson('{"a": ').errors, isNotEmpty);
      expect(parseFlatJson('{"a": 1}').errors, isNotEmpty);
      expect(parseFlatJson('[]').errors, isNotEmpty);
    });
  });

  test('placeholders extracts names', () {
    expect(placeholders('{count} of {total} {}'), {'count', 'total', ''});
    expect(placeholders('plain'), isEmpty);
  });

  group('checkL10n', () {
    FlatJson json(Map<String, String> m) => FlatJson(m, [], []);

    test('flags missing keys, missing translations and placeholder drift', () {
      final report = checkL10n(
        usages: const [
          KeyUsage('Home', 'lib/a.dart', 3),
          KeyUsage('Nope', 'lib/b.dart', 9),
        ],
        locales: {
          'en': json({
            'Home': 'Home',
            'Cart {count}': 'Cart {count}',
            'Old': 'Old',
          }),
          'de': json({'Home': 'Start', 'Cart {count}': 'Warenkorb {n}'}),
          'fr': json({'Home': 'Accueil'}),
        },
      );
      expect(report.errors, contains(contains('lib/b.dart:9: key "Nope"')));
      expect(
        report.errors,
        contains(contains('de.json: placeholders of "Cart {count}"')),
      );
      expect(
        report.errors,
        contains('assets/l10n/fr.json: missing key "Cart {count}"'),
      );
      expect(report.errors, contains('assets/l10n/fr.json: missing key "Old"'));
      expect(report.warnings, contains(contains('"Old" is not used')));
    });

    test('a complete set is clean apart from unused-key warnings', () {
      final report = checkL10n(
        usages: const [KeyUsage('Home', 'lib/a.dart', 1)],
        locales: {
          'en': json({'Home': 'Home'}),
          'de': json({'Home': 'Start'}),
        },
      );
      expect(report.errors, isEmpty);
      expect(report.warnings, isEmpty);
    });
  });

  test(
    'encodeFlatJson matches the files on disk (2 spaces, trailing newline)',
    () {
      expect(encodeFlatJson({'a': 'ä'}), '{\n  "a": "ä"\n}\n');
    },
  );
}
