/// The website's `sanitizeProductDescription` (`product-description.ts`): the
/// seller's HTML minus executable markup, plus `https:` on protocol-relative
/// image addresses (`//img.alicdn.com/...`), which have no base page here.
String sanitizeProductDescription(String html) {
  final quoted = r'''(?:"[^"]*"|'[^']*'|[^\s>]+)''';
  return html
      .replaceAll(
        RegExp(r'<script\b[^>]*>[\s\S]*?</script>', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'<style\b[^>]*>[\s\S]*?</style>', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(
          r'</?(?:script|iframe|object|embed|link|meta|base|form|input|button|textarea|style)\b[^>]*>',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(
        RegExp('\\s+on[a-z]+\\s*=\\s*$quoted', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(
          r'''\s(?:href|src|xlink:href)\s*=\s*(["'])\s*javascript:[^"']*\1''',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAllMapped(
        RegExp(r'''(\s(?:data-)?src\s*=\s*["'])//''', caseSensitive: false),
        (m) => '${m[1]}https://',
      );
}
