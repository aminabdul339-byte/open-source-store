import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/session/session_provider.dart';

/// Builds [builder] for the signed-in customer and sends a signed-out one to
/// Login (returning to [location]). The router gates direct links; a pushed
/// page also has to react to the session ending while it is open.
class SignedInGate extends ConsumerWidget {
  const SignedInGate({
    super.key,
    required this.location,
    required this.builder,
    required this.placeholder,
  });

  final String location;
  final Widget Function(SignedIn session) builder;
  final Widget placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session is SignedIn) return builder(session);
    if (session is SignedOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && ref.read(sessionProvider) is SignedOut) {
          LoginRoute(from: location).go(context);
        }
      });
    }
    return placeholder;
  }
}
