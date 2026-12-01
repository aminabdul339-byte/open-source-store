import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../data/auth_repository.dart';

/// Lets a screen reset the widget after a submit (a Turnstile token is single
/// use) and clears the token it holds.
class TurnstileController {
  VoidCallback? _onReset;

  /// Called by the view that shows the widget.
  void bind(VoidCallback onReset) => _onReset = onReset;

  /// Called by that view when it goes away.
  void unbind(VoidCallback onReset) {
    if (_onReset == onReset) _onReset = null;
  }

  /// Asks the widget for a new challenge. No-op when it is not shown.
  void reset() => _onReset?.call();
}

/// Everything a Turnstile view needs; see [turnstileViewBuilderProvider].
class TurnstileViewConfig {
  const TurnstileViewConfig({
    required this.siteKey,
    required this.controller,
    required this.onToken,
  });

  final String siteKey;
  final TurnstileController controller;

  /// A fresh token, or null when it expired / failed / was reset.
  final ValueChanged<String?> onToken;
}

typedef TurnstileViewBuilder = Widget Function(TurnstileViewConfig config);

/// The real view is a WebView; widget tests override this with a fake so no
/// platform view is created.
final turnstileViewBuilderProvider = Provider<TurnstileViewBuilder>(
  (ref) =>
      (config) => TurnstileWebView(
        key: ValueKey(config.siteKey),
        siteKey: config.siteKey,
        siteOrigin: ref.watch(siteOriginProvider),
        controller: config.controller,
        onToken: config.onToken,
      ),
);

/// The Turnstile box of the canvas (300 x 65). Show it only when
/// `SecurityConfig.showsWidget(action)`.
class TurnstileField extends ConsumerWidget {
  const TurnstileField({
    super.key,
    required this.siteKey,
    required this.controller,
    required this.onToken,
  });

  final String siteKey;
  final TurnstileController controller;
  final ValueChanged<String?> onToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ref.watch(turnstileViewBuilderProvider)(
        TurnstileViewConfig(
          siteKey: siteKey,
          controller: controller,
          onToken: onToken,
        ),
      ),
    );
  }
}

const _siteKeyPattern = r'^[0-9A-Za-z_-]{1,128}$';

/// The page the WebView loads. Returns null for a site key that is not a plain
/// token (never interpolate anything else into the script).
///
/// Messages to Dart go through the `TurnstileBridge` JavaScript channel as
/// JSON `{type, value}`: `ready`, `token`, `expired`, `error`.
String? buildTurnstileHtml(String siteKey) {
  if (!RegExp(_siteKeyPattern).hasMatch(siteKey)) return null;
  final key = jsonEncode(siteKey);
  return '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<style>
html, body { margin: 0; padding: 0; background: transparent; overflow: hidden; }
#w { width: 300px; height: 65px; transform-origin: 0 0; }
</style>
<script>
var widgetId = null;
function post(type, value) {
  TurnstileBridge.postMessage(JSON.stringify({type: type, value: value === undefined ? null : value}));
}
function onTurnstileLoaded() {
  var k = Math.min(1, window.innerWidth / 300);
  document.getElementById('w').style.transform = 'scale(' + k + ')';
  widgetId = turnstile.render('#w', {
    sitekey: $key,
    theme: 'light',
    callback: function (token) { post('token', token); },
    'expired-callback': function () { post('expired'); },
    'timeout-callback': function () { post('expired'); },
    'error-callback': function (code) { post('error', String(code)); return true; }
  });
  post('ready');
}
function resetTurnstile() {
  if (widgetId !== null) { turnstile.reset(widgetId); post('expired'); }
}
</script>
<script src="https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit&onload=onTurnstileLoaded" async defer onerror="post('error', 'load')"></script>
</head>
<body><div id="w"></div></body>
</html>
''';
}

/// A decoded `TurnstileBridge` message.
class TurnstileMessage {
  const TurnstileMessage(this.type, this.value);

  final String type;
  final String? value;

  static TurnstileMessage? parse(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['type'] is! String) return null;
      final value = json['value'];
      return TurnstileMessage(
        json['type'] as String,
        value is String ? value : null,
      );
    } on FormatException {
      return null;
    }
  }
}

/// Whether the WebView may navigate to [url]: its own page, the Cloudflare
/// challenge frames, and nothing else (no stray links opening inside it).
bool turnstileNavigationAllowed(
  String url, {
  required bool isMainFrame,
  required String siteOrigin,
}) {
  if (!isMainFrame) return true;
  if (url == 'about:blank') return true;
  if (siteOrigin.isNotEmpty && url.startsWith(siteOrigin)) return true;
  final host = Uri.tryParse(url)?.host ?? '';
  return host == 'cloudflare.com' || host.endsWith('.cloudflare.com');
}

/// Renders the Turnstile widget on the site's hostname (`baseUrl`), so the
/// widget's allowed-hostname check passes.
class TurnstileWebView extends StatefulWidget {
  const TurnstileWebView({
    super.key,
    required this.siteKey,
    required this.siteOrigin,
    required this.controller,
    required this.onToken,
  });

  final String siteKey;

  /// The page's base URL (the environment's site origin).
  final String siteOrigin;
  final TurnstileController controller;
  final ValueChanged<String?> onToken;

  @override
  State<TurnstileWebView> createState() => _TurnstileWebViewState();
}

class _TurnstileWebViewState extends State<TurnstileWebView> {
  late final WebViewController _web;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              turnstileNavigationAllowed(
                request.url,
                isMainFrame: request.isMainFrame,
                siteOrigin: widget.siteOrigin,
              )
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) _fail();
          },
        ),
      )
      ..addJavaScriptChannel(
        'TurnstileBridge',
        onMessageReceived: (message) => _onMessage(message.message),
      );
    widget.controller.bind(_reset);
    _load();
  }

  @override
  void dispose() {
    widget.controller.unbind(_reset);
    super.dispose();
  }

  void _load() {
    final html = buildTurnstileHtml(widget.siteKey);
    if (html == null) {
      _fail();
      return;
    }
    // baseUrl: the widget sees the site's hostname, which the site key allows.
    _web.loadHtmlString(html, baseUrl: widget.siteOrigin);
  }

  void _fail() {
    widget.onToken(null);
    if (mounted) {
      setState(() {
        _failed = true;
        _ready = false;
      });
    }
  }

  void _onMessage(String raw) {
    final message = TurnstileMessage.parse(raw);
    if (message == null || !mounted) return;
    switch (message.type) {
      case 'ready':
        setState(() {
          _ready = true;
          _failed = false;
        });
      case 'token':
        widget.onToken(message.value);
      case 'expired':
        widget.onToken(null);
      case 'error':
        _fail();
    }
  }

  void _reset() {
    widget.onToken(null);
    if (_failed) return;
    _web.runJavaScript('resetTurnstile()');
  }

  void _retry() {
    setState(() {
      _failed = false;
      _ready = false;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The security check couldn’t load Check your connection, then try again'
                  .tr(),
              style: TextStyle(fontSize: 14.sp, color: AppColors.primary),
            ),
            SizedBox(height: 6.w),
            InkWell(
              onTap: _retry,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8.w),
                child: Text(
                  'Try again'.tr(),
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(0.0, 300.0)
            : 300.0;
        final height = 65.0 * (width / 300.0);
        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: WebViewWidget(controller: _web)),
              // Covers the blank platform view until the widget has rendered.
              if (!_ready)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      border: Border.all(color: const Color(0xFFD0D0D0)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Center(child: AppSpinner(size: 22)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
