import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/env.dart';
import '../../app/router.dart';
import '../../app/site_links.dart';
import '../../core/ui/coming_soon.dart';
import '../../core/ui/external_actions.dart';
import '../../core/ui/in_app_browser.dart';
import '../../core/ui/toaster.dart';
import 'data/help_content.dart';

void openHelpSearch(BuildContext context, {String? categoryId, String? query}) {
  final location = HelpSearchRoute(q: query).location;
  final uri = Uri.parse(location);
  unawaited(
    context.push<void>(
      categoryId == null
          ? location
          : uri
                .replace(
                  queryParameters: {
                    ...uri.queryParameters,
                    'category_id': categoryId,
                  },
                )
                .toString(),
    ),
  );
}

Future<bool> openHelpLink(
  BuildContext context,
  WidgetRef ref,
  String href, {
  HelpContent? content,
}) async {
  final link = Uri.tryParse(href);
  if (link == null || href.isEmpty) return true;
  if (href.startsWith('#')) return false; // Let HtmlWidget handle anchors.

  final origin = Uri.parse(ref.read(appEnvironmentProvider).siteOrigin);
  final url = origin.resolveUri(link);
  final params = url.queryParameters;
  if (url.scheme == 'http' || url.scheme == 'https') {
    if (url.origin == origin.origin) {
      final path = url.path;
      if (path == '/help-center/search') {
        openHelpSearch(
          context,
          categoryId: params['category_id'],
          query: params['keyword'] ?? params['q'],
        );
        return true;
      }

      if (path == '/help-center/info' && params['type'] == 'article') {
        final article = content?.articleById(params['id']);
        if (article == null) {
          ref.read(toasterProvider).error('Article not found'.tr());
        } else {
          unawaited(HelpArticleRoute(slug: article.slug).push<void>(context));
        }
        return true;
      }

      final route = siteRouteForUrl(url);
      if (route != null) {
        unawaited(route.push<void>(context));
      } else {
        // A website page the app has no screen for yet.
        showComingSoon(ref);
      }
    } else {
      await ref.read(inAppBrowserProvider)(url);
    }
    return true;
  }

  if (url.scheme == 'mailto' || url.scheme == 'tel') {
    final toast = ref.read(toasterProvider);
    final open = ref.read(externalUrlOpenerProvider);
    try {
      if (await open(url)) return true;
    } on Exception {
      // A missing handler and a platform launch failure have the same result.
    }
    toast.error('Something went wrong'.tr());
  }
  return true;
}
