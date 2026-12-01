import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'auth_redirect.dart';

/// Back / close for screens that may be opened by a push or by a deep link:
/// pops when there is something to pop to, else goes to [fallback].
void popOrGo(BuildContext context, String fallback) {
  final router = GoRouter.of(context);
  if (router.canPop()) {
    router.pop();
  } else {
    router.go(fallback);
  }
}

/// Leaves a sign-in / register screen after the session exists: to [from] when
/// it is a safe in-app path, else the Me tab.
///
/// The router's redirect does this when the screen is the base location (deep
/// link or gate redirect), but go_router ignores pushed routes when it
/// re-runs redirects, so a screen opened with `push` must navigate itself.
void goAfterSignIn(BuildContext context, {String? from}) =>
    GoRouter.maybeOf(context)?.go(safeFromPath(from) ?? '/me');
