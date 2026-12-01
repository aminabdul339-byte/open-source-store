import 'dart:collection';

import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/notifications/models/notification.dart';
import '../unread_message_count.dart';

part 'notifications.g.dart';

/// The API's notification (named apart from Flutter's `Notification`).
typedef AppNotification = Notification;

/// The customer's latest notifications (`GET /api/notifications`: the 20 most
/// recent, not paginated). Empty when signed out. Rows keep their unread state
/// from the last fetch so the customer can see what was new.
@Riverpod(retry: noRetry)
class Notifications extends _$Notifications {
  final _pendingReads = Queue<SignedIn>();
  List<AppNotification>? _lastChecked;
  KeepAliveLink? _readRequest;

  @override
  Future<List<AppNotification>> build() async {
    if (_readRequest != null) _readRequest = ref.keepAlive();
    if (ref.watch(sessionProvider) is! SignedIn) return const [];
    final response = await guardApi(
      () => ref.read(apiProvider).notifications.listNotifications(),
    );
    return response.data;
  }

  /// Marks unread notifications on the server once per loaded list.
  Future<void> markAllReadOnServer(List<AppNotification> items) async {
    if (identical(items, _lastChecked)) return;
    _lastChecked = items;
    if (!items.any((item) => !item.read)) return;

    final session = ref.read(sessionProvider);
    if (session is! SignedIn) return;
    _pendingReads.addLast(session);
    if (_readRequest != null) return;

    _readRequest = ref.keepAlive();
    try {
      // A refresh can finish during a POST. Drain its request in order.
      while (ref.mounted && _pendingReads.isNotEmpty) {
        final queuedSession = _pendingReads.removeFirst();
        if (!identical(queuedSession, ref.read(sessionProvider))) continue;
        try {
          await guardApi(
            () => ref.read(apiProvider).notifications.readNotifications(),
          );
          if (ref.mounted) ref.invalidate(unreadMessageCountProvider);
        } on ApiFailure {
          // Try again on the next successful load with unread items.
        }
      }
    } finally {
      _readRequest!.close();
      _readRequest = null;
    }
  }
}
