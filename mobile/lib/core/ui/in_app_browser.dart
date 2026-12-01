import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart' as tabs;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'toaster.dart';

/// Opens a web page in the in-app browser (Chrome Custom Tabs on Android,
/// SFSafariViewController on iOS), for website pages the app has no screen
/// for. A provider so widget tests can record the URLs.
typedef InAppBrowserOpener = Future<void> Function(Uri url);

final inAppBrowserProvider = Provider<InAppBrowserOpener>((ref) {
  final toaster = ref.read(toasterProvider);
  return (url) async {
    try {
      await tabs.launchUrl(url);
    } on Object {
      toaster.error('Something went wrong'.tr());
    }
  };
});

/// Stripe uses a full-screen Safari view so the Flutter view emits a resumed
/// lifecycle event on dismissal. The launch future reports presentation.
final paymentBrowserProvider = Provider<InAppBrowserOpener>(
  (ref) =>
      (url) => tabs.launchUrl(
        url,
        safariVCOptions: const tabs.SafariViewControllerOptions(
          modalPresentationStyle:
              tabs.ViewControllerModalPresentationStyle.fullScreen,
        ),
      ),
);
