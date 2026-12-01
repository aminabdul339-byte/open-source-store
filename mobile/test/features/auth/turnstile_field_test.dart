import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/auth/widgets/turnstile_field.dart';

void main() {
  group('buildTurnstileHtml', () {
    test('embeds the site key and the explicit-render script', () {
      final html = buildTurnstileHtml('1x00000000000000000000AA')!;
      expect(html, contains('"1x00000000000000000000AA"'));
      expect(
        html,
        contains(
          'https://challenges.cloudflare.com/turnstile/v0/api.js'
          '?render=explicit&onload=onTurnstileLoaded',
        ),
      );
      expect(html, contains('TurnstileBridge.postMessage'));
      expect(html, contains('function resetTurnstile'));
    });

    test('refuses a site key that is not a plain token', () {
      expect(buildTurnstileHtml(''), isNull);
      expect(buildTurnstileHtml('abc"</script><script>alert(1)'), isNull);
      expect(buildTurnstileHtml('key with space'), isNull);
    });
  });

  group('TurnstileMessage.parse', () {
    test('reads type and value', () {
      final token = TurnstileMessage.parse('{"type":"token","value":"abc"}')!;
      expect(token.type, 'token');
      expect(token.value, 'abc');
      expect(
        TurnstileMessage.parse('{"type":"ready","value":null}')!.value,
        null,
      );
    });

    test('ignores anything else', () {
      expect(TurnstileMessage.parse('not json'), isNull);
      expect(TurnstileMessage.parse('[1]'), isNull);
      expect(TurnstileMessage.parse('{"value":"x"}'), isNull);
    });
  });

  group('turnstileNavigationAllowed', () {
    bool allowed(String url, {bool main = true}) => turnstileNavigationAllowed(
      url,
      isMainFrame: main,
      siteOrigin: 'https://shop.example',
    );

    test('allows the page, about:blank and Cloudflare', () {
      expect(allowed('about:blank'), isTrue);
      expect(allowed('https://shop.example/'), isTrue);
      expect(allowed('https://challenges.cloudflare.com/cdn-cgi/x'), isTrue);
    });

    test('blocks other main-frame navigations, allows sub-frames', () {
      expect(allowed('https://evil.example/'), isFalse);
      expect(allowed('https://notcloudflare.com/'), isFalse);
      expect(allowed('https://evil.example/', main: false), isTrue);
    });
  });

  test('controller reset is a no-op until a view binds, then calls it', () {
    final controller = TurnstileController()..reset();
    var resets = 0;
    void onReset() => resets++;
    controller
      ..bind(onReset)
      ..reset();
    expect(resets, 1);
    controller
      ..unbind(onReset)
      ..reset();
    expect(resets, 1);
  });
}
