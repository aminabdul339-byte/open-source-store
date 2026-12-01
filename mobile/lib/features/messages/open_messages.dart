import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import 'unread_message_count.dart';

/// Opens Messages from a bell; the badge refetches when the customer comes
/// back (they may have read messages there).
Future<void> openMessages(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  return const MessagesRoute().push<void>(context).whenComplete(() {
    container.invalidate(unreadMessageCountProvider);
  });
}

/// For `onTap` callbacks.
void openMessagesFrom(BuildContext context) => unawaited(openMessages(context));
