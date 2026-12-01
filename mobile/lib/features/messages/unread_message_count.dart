import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/api/api_error_mapper.dart';
import '../../core/api/dio_provider.dart';
import '../../core/api/no_retry.dart';
import '../../core/session/session_provider.dart';

part 'unread_message_count.g.dart';

/// Unread notifications among the latest ones (`GET /api/notifications`,
/// which returns the 20 most recent), for the Home bell badge. 0 when signed
/// out. Not kept alive: Home refetches it when it is shown again.
/// Messages invalidates it after marking notifications read on the server
/// and on pull to refresh. The bell also refetches after the page closes.
@Riverpod(retry: noRetry)
Future<int> unreadMessageCount(Ref ref) async {
  if (ref.watch(sessionProvider) is! SignedIn) return 0;
  final response = await guardApi(
    () => ref.read(apiProvider).notifications.listNotifications(),
  );
  return response.data.where((notification) => !notification.read).length;
}
