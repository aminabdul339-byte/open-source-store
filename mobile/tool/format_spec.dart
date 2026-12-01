// Pretty-prints (and normalises) a downloaded OpenAPI spec for stable diffs.
// Usage: dart run tool/format_spec.dart <input.json> <output.json>
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: format_spec.dart <input.json> <output.json>');
    exit(64);
  }
  final spec = jsonDecode(File(args[0]).readAsStringSync());
  File(
    args[1],
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(spec)}\n');
}
