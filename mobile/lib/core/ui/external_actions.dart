import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

/// Opens [url] outside the app (the browser or the app that handles it, such
/// as WhatsApp); false when nothing could open it. A provider so widget tests
/// can record the URLs.
typedef ExternalUrlOpener = Future<bool> Function(Uri url);

final externalUrlOpenerProvider = Provider<ExternalUrlOpener>(
  (ref) =>
      (url) => launcher.launchUrl(
        url,
        mode: launcher.LaunchMode.externalApplication,
      ),
);

/// Opens the system share sheet with [text]; [origin] is where an iPad
/// anchors its popover.
typedef SystemShare = Future<void> Function(String text, {Rect? origin});

final systemShareProvider = Provider<SystemShare>(
  (ref) =>
      (text, {origin}) => SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: origin),
      ),
);

typedef SystemFileShare = Future<void> Function(
  XFile file, {
  required String fileName,
  required Rect origin,
});

final systemFileShareProvider = Provider<SystemFileShare>(
  (ref) =>
      (file, {required fileName, required origin}) => SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [fileName],
          sharePositionOrigin: origin,
        ),
      ),
);
