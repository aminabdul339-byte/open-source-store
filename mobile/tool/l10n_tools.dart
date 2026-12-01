// Parsing and checking logic shared by tool/check_l10n.dart and
// tool/extract_l10n.dart. Pure Dart (no Flutter), unit-tested in test/tool/.
//
// How keys are found in lib/**/*.dart:
//   * a string literal directly before `.tr(` or `.plural(`:
//       'Home'.tr(), 'Cart, {count} items'.tr(namedArgs: {...}), and literals
//       split over lines or adjacent ('a' 'b').tr()
//   * every literal inside a parenthesised receiver:
//       (cond ? 'Show password' : 'Hide password').tr()
//   * a top level `tr('key')` / `plural('key', n)` call
//   * an explicit annotation for keys that are not literals at the call site:
//       // l10n-keys: "Something went wrong", "Your session has expired"
//     The annotation counts wherever it is, and it silences the "dynamic key"
//     warning for a `.tr()` call within the three lines below it.
import 'dart:convert';
import 'dart:io';

/// A translation key used in code (or declared by an annotation).
class KeyUsage {
  const KeyUsage(this.key, this.file, this.line);

  final String key;
  final String file;
  final int line;

  @override
  String toString() => '$file:$line "$key"';
}

/// A `.tr()` call whose key is not a literal and not covered by an annotation.
class DynamicCall {
  const DynamicCall(this.file, this.line, this.detail);

  final String file;
  final int line;
  final String detail;
}

class ScanResult {
  ScanResult(this.usages, this.dynamicCalls);

  final List<KeyUsage> usages;
  final List<DynamicCall> dynamicCalls;
}

enum _Kind { str, ident, punct, comment }

class _Tok {
  _Tok(this.kind, this.text, this.line, {this.dynamic = false});

  final _Kind kind;
  final String text;
  final int line;

  /// A string with `$x` / `${...}` interpolation (never a valid key).
  final bool dynamic;
}

/// Minimal Dart tokenizer: strings (with interpolation and escapes), comments,
/// identifiers and single-character punctuation. Enough to find call sites
/// without being fooled by keys inside comments or other strings.
class _Lexer {
  _Lexer(this.s);

  final String s;
  int i = 0;
  int line = 1;
  final List<_Tok> out = [];

  static bool _isIdentStart(int c) =>
      (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95 || c == 36;
  static bool _isIdentPart(int c) => _isIdentStart(c) || (c >= 48 && c <= 57);

  void lexCode({required bool interpolation}) {
    var depth = 0;
    while (i < s.length) {
      final c = s.codeUnitAt(i);
      if (c == 10) {
        line++;
        i++;
      } else if (c == 32 || c == 9 || c == 13) {
        i++;
      } else if (s.startsWith('//', i)) {
        final start = i;
        while (i < s.length && s.codeUnitAt(i) != 10) {
          i++;
        }
        out.add(_Tok(_Kind.comment, s.substring(start, i), line));
      } else if (s.startsWith('/*', i)) {
        final startLine = line;
        final start = i;
        var nest = 0;
        do {
          if (s.startsWith('/*', i)) {
            nest++;
            i += 2;
          } else if (s.startsWith('*/', i)) {
            nest--;
            i += 2;
          } else {
            if (s.codeUnitAt(i) == 10) line++;
            i++;
          }
        } while (nest > 0 && i < s.length);
        out.add(_Tok(_Kind.comment, s.substring(start, i), startLine));
      } else if (c == 39 || c == 34) {
        _string(raw: false);
      } else if (c == 114 &&
          i + 1 < s.length &&
          (s.codeUnitAt(i + 1) == 39 || s.codeUnitAt(i + 1) == 34)) {
        i++;
        _string(raw: true);
      } else if (c == 123) {
        depth++;
        out.add(_Tok(_Kind.punct, '{', line));
        i++;
      } else if (c == 125) {
        if (interpolation && depth == 0) {
          i++;
          return;
        }
        depth--;
        out.add(_Tok(_Kind.punct, '}', line));
        i++;
      } else if (_isIdentStart(c)) {
        final start = i;
        while (i < s.length && _isIdentPart(s.codeUnitAt(i))) {
          i++;
        }
        out.add(_Tok(_Kind.ident, s.substring(start, i), line));
      } else {
        out.add(_Tok(_Kind.punct, s[i], line));
        i++;
      }
    }
  }

  void _string({required bool raw}) {
    final quote = s[i];
    final triple = s.startsWith(quote * 3, i);
    final startLine = line;
    i += triple ? 3 : 1;
    final buf = StringBuffer();
    var isDynamic = false;
    while (i < s.length) {
      final ch = s[i];
      if (triple ? s.startsWith(quote * 3, i) : ch == quote) {
        i += triple ? 3 : 1;
        break;
      }
      if (ch == '\n') {
        if (!triple) break; // unterminated; stop to avoid swallowing the file
        line++;
      }
      if (!raw && ch == r'\' && i + 1 < s.length) {
        i++;
        final e = s[i];
        switch (e) {
          case 'n':
            buf.write('\n');
          case 't':
            buf.write('\t');
          case 'r':
            buf.write('\r');
          case 'b':
            buf.write('\b');
          case 'f':
            buf.write('\f');
          case 'v':
            buf.write('\v');
          case 'x':
            final hex = s.substring(i + 1, i + 3);
            buf.writeCharCode(int.parse(hex, radix: 16));
            i += 2;
          case 'u':
            if (s[i + 1] == '{') {
              final end = s.indexOf('}', i);
              buf.writeCharCode(int.parse(s.substring(i + 2, end), radix: 16));
              i = end;
            } else {
              buf.writeCharCode(
                int.parse(s.substring(i + 1, i + 5), radix: 16),
              );
              i += 4;
            }
          default:
            if (e == '\n') line++;
            buf.write(e);
        }
        i++;
        continue;
      }
      if (!raw && ch == r'$') {
        if (i + 1 < s.length && s[i + 1] == '{') {
          isDynamic = true;
          i += 2;
          lexCode(interpolation: true);
          continue;
        }
        if (i + 1 < s.length && _isIdentStart(s.codeUnitAt(i + 1))) {
          isDynamic = true;
          i++;
          while (i < s.length && _isIdentPart(s.codeUnitAt(i))) {
            i++;
          }
          continue;
        }
      }
      buf.write(ch);
      i++;
    }
    out.add(_Tok(_Kind.str, buf.toString(), startLine, dynamic: isDynamic));
  }
}

final _annotation = RegExp(r'l10n-keys:(.*)');
final _quoted = RegExp(r'"((?:[^"\\]|\\.)*)"');

/// Keys declared by one `// l10n-keys: "A", "B"` comment.
List<String> parseAnnotation(String comment) {
  final m = _annotation.firstMatch(comment);
  if (m == null) return const [];
  return [
    for (final q in _quoted.allMatches(m.group(1)!))
      jsonDecode('"${q.group(1)}"') as String,
  ];
}

const _callNames = {'tr', 'plural'};
const _groupingKeywords = {'return', 'await', 'yield', 'case', 'in', 'is'};

/// Finds the translation keys used in [source] (the text of [file]).
ScanResult scanSource(String source, String file) {
  final lexer = _Lexer(source)..lexCode(interpolation: false);
  final comments = [
    for (final t in lexer.out)
      if (t.kind == _Kind.comment) t,
  ];
  final code = [
    for (final t in lexer.out)
      if (t.kind != _Kind.comment) t,
  ];

  final usages = <KeyUsage>[];
  final annotationLines = <int>[];
  for (final c in comments) {
    final keys = parseAnnotation(c.text);
    if (keys.isEmpty) continue;
    annotationLines.add(c.line);
    for (final k in keys) {
      usages.add(KeyUsage(k, file, c.line));
    }
  }

  final dynamicCalls = <DynamicCall>[];
  void dynamicCall(int line, String detail) {
    final annotated = annotationLines.any((l) => l <= line && line - l <= 3);
    if (!annotated) dynamicCalls.add(DynamicCall(file, line, detail));
  }

  bool isP(int idx, String p) =>
      idx >= 0 &&
      idx < code.length &&
      code[idx].kind == _Kind.punct &&
      code[idx].text == p;

  for (var i = 0; i < code.length; i++) {
    final t = code[i];
    if (t.kind != _Kind.ident || !_callNames.contains(t.text)) continue;
    if (!isP(i + 1, '(')) continue;

    if (!isP(i - 1, '.')) {
      // Top level tr('key') / plural('key', n).
      if (i + 2 < code.length &&
          code[i + 2].kind == _Kind.str &&
          i > 0 &&
          code[i - 1].kind != _Kind.ident) {
        final k = code[i + 2];
        if (k.dynamic) {
          dynamicCall(t.line, 'interpolated key');
        } else {
          usages.add(KeyUsage(k.text, file, k.line));
        }
      }
      continue;
    }

    // `<receiver>.tr(`: find the receiver tokens.
    final j = i - 2;
    if (j < 0) continue;
    final recv = code[j];
    if (recv.kind == _Kind.str) {
      var start = j;
      while (start - 1 >= 0 && code[start - 1].kind == _Kind.str) {
        start--;
      }
      final parts = code.sublist(start, j + 1);
      if (parts.any((p) => p.dynamic)) {
        dynamicCall(t.line, 'interpolated key');
      } else {
        usages.add(
          KeyUsage(parts.map((p) => p.text).join(), file, parts.first.line),
        );
      }
    } else if (isP(j, ')')) {
      var depth = 0;
      var open = -1;
      for (var k = j; k >= 0; k--) {
        if (isP(k, ')')) depth++;
        if (isP(k, '(') && --depth == 0) {
          open = k;
          break;
        }
      }
      final before = open > 0 ? code[open - 1] : null;
      final isCall =
          before != null &&
          before.kind == _Kind.ident &&
          !_groupingKeywords.contains(before.text);
      // Adjacent literals concatenate: ('a' 'b') is the single key "ab".
      final literals = <_Tok>[];
      if (!isCall) {
        for (var k = open + 1; k < j; k++) {
          if (code[k].kind != _Kind.str) continue;
          final prev = literals.isEmpty ? null : literals.last;
          if (prev != null && k > 0 && code[k - 1].kind == _Kind.str) {
            literals[literals.length - 1] = _Tok(
              _Kind.str,
              prev.text + code[k].text,
              prev.line,
              dynamic: prev.dynamic || code[k].dynamic,
            );
          } else {
            literals.add(code[k]);
          }
        }
      }
      if (literals.isEmpty || literals.any((l) => l.dynamic)) {
        dynamicCall(t.line, 'non-literal key expression');
      }
      for (final l in literals.where((l) => !l.dynamic)) {
        usages.add(KeyUsage(l.text, file, l.line));
      }
    } else {
      dynamicCall(t.line, 'non-literal key "${recv.text}"');
    }
  }
  return ScanResult(usages, dynamicCalls);
}

/// Scans `lib/` under [root] (skipping generated code).
ScanResult scanLib(Directory root) {
  final usages = <KeyUsage>[];
  final dynamicCalls = <DynamicCall>[];
  final lib = Directory('${root.path}/lib');
  final files = lib.listSync(recursive: true).whereType<File>().where((f) {
    final p = f.path.replaceAll(r'\', '/');
    return p.endsWith('.dart') &&
        !p.contains('/lib/gen/') &&
        !p.endsWith('.g.dart') &&
        !p.endsWith('.freezed.dart');
  }).toList()..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final rel = f.path.substring(root.path.length + 1).replaceAll(r'\', '/');
    final r = scanSource(f.readAsStringSync(), rel);
    usages.addAll(r.usages);
    dynamicCalls.addAll(r.dynamicCalls);
  }
  return ScanResult(usages, dynamicCalls);
}

/// A flat `{"key": "value"}` translation file.
class FlatJson {
  FlatJson(this.entries, this.duplicates, this.errors);

  /// Insertion-ordered key -> value.
  final Map<String, String> entries;
  final List<String> duplicates;
  final List<String> errors;
}

FlatJson parseFlatJson(String raw) {
  final entries = <String, String>{};
  final duplicates = <String>[];
  final errors = <String>[];
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException catch (e) {
    return FlatJson(entries, duplicates, ['invalid JSON: ${e.message}']);
  }
  if (decoded is! Map<String, dynamic>) {
    return FlatJson(entries, duplicates, ['top level must be an object']);
  }
  decoded.forEach((k, v) {
    if (v is String) {
      entries[k] = v;
    } else {
      errors.add('value of "$k" is not a string');
    }
  });
  // jsonDecode keeps the last duplicate silently: scan the raw top-level keys.
  final seen = <String>{};
  var depth = 0;
  for (var i = 0; i < raw.length; i++) {
    final c = raw[i];
    if (c == '"') {
      final start = i++;
      while (i < raw.length && raw[i] != '"') {
        if (raw[i] == r'\') i++;
        i++;
      }
      if (depth == 1) {
        var j = i + 1;
        while (j < raw.length && ' \t\r\n'.contains(raw[j])) {
          j++;
        }
        if (j < raw.length && raw[j] == ':') {
          final key = jsonDecode(raw.substring(start, i + 1)) as String;
          if (!seen.add(key)) duplicates.add(key);
        }
      }
    } else if (c == '{' || c == '[') {
      depth++;
    } else if (c == '}' || c == ']') {
      depth--;
    }
  }
  return FlatJson(entries, duplicates, errors);
}

/// Placeholder names in a translation: `{count}` -> `count`, `{}` -> ``.
Set<String> placeholders(String value) => {
  for (final m in RegExp(r'\{(\w*)\}').allMatches(value)) m.group(1)!,
};

String encodeFlatJson(Map<String, String> entries) =>
    '${const JsonEncoder.withIndent('  ').convert(entries)}\n';

class L10nIssue {
  const L10nIssue(this.message);

  final String message;
}

class L10nReport {
  final errors = <String>[];
  final warnings = <String>[];
}

/// Compares code usage with the locale files. [locales] maps a locale code
/// (file name without `.json`) to its parsed file; `en` is the source.
L10nReport checkL10n({
  required List<KeyUsage> usages,
  required Map<String, FlatJson> locales,
  List<DynamicCall> dynamicCalls = const [],
}) {
  final report = L10nReport();
  final en = locales['en'];
  if (en == null) {
    report.errors.add('assets/l10n/en.json not found');
    return report;
  }
  for (final entry in locales.entries) {
    final file = 'assets/l10n/${entry.key}.json';
    for (final e in entry.value.errors) {
      report.errors.add('$file: $e');
    }
    for (final d in entry.value.duplicates) {
      report.errors.add('$file: duplicate key "$d"');
    }
  }
  final usedKeys = <String>{};
  final reported = <String>{};
  for (final u in usages) {
    usedKeys.add(u.key);
    if (!en.entries.containsKey(u.key) && reported.add(u.key)) {
      report.errors.add(
        '${u.file}:${u.line}: key "${u.key}" is missing from assets/l10n/en.json',
      );
    }
  }
  for (final d in dynamicCalls) {
    report.warnings.add(
      '${d.file}:${d.line}: ${d.detail}; add a "// l10n-keys: ..." annotation',
    );
  }
  for (final entry in locales.entries) {
    if (entry.key == 'en') continue;
    final file = 'assets/l10n/${entry.key}.json';
    for (final k in en.entries.keys) {
      final v = entry.value.entries[k];
      if (v == null) {
        report.errors.add('$file: missing key "$k"');
        continue;
      }
      final want = placeholders(en.entries[k]!);
      final got = placeholders(v);
      if (!(want.length == got.length && want.containsAll(got))) {
        report.errors.add(
          '$file: placeholders of "$k" are {${got.join('}, {')}} but en.json has {${want.join('}, {')}}',
        );
      }
    }
    for (final k in entry.value.entries.keys) {
      if (!en.entries.containsKey(k)) {
        report.warnings.add('$file: key "$k" is not in en.json');
      }
    }
  }
  for (final k in en.entries.keys) {
    if (!usedKeys.contains(k)) {
      report.warnings.add('assets/l10n/en.json: key "$k" is not used in lib/');
    }
  }
  return report;
}

/// Loads every `assets/l10n/*.json` under [root].
Map<String, FlatJson> loadLocales(Directory root) {
  final dir = Directory('${root.path}/assets/l10n');
  final files = dir.listSync().whereType<File>().where(
    (f) => f.path.endsWith('.json'),
  );
  return {
    for (final f in files)
      f.uri.pathSegments.last.replaceAll('.json', ''): parseFlatJson(
        f.readAsStringSync(),
      ),
  };
}

/// Project root (the folder holding `lib/`) from `--root` or the script path.
Directory resolveRoot(List<String> args) {
  final i = args.indexOf('--root');
  if (i >= 0 && i + 1 < args.length) return Directory(args[i + 1]).absolute;
  return File(Platform.script.toFilePath()).parent.parent;
}
