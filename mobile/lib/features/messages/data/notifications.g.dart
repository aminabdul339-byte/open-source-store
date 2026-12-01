// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notifications.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The customer's latest notifications (`GET /api/notifications`: the 20 most
/// recent, not paginated). Empty when signed out. Rows keep their unread state
/// from the last fetch so the customer can see what was new.

@ProviderFor(Notifications)
final notificationsProvider = NotificationsProvider._();

/// The customer's latest notifications (`GET /api/notifications`: the 20 most
/// recent, not paginated). Empty when signed out. Rows keep their unread state
/// from the last fetch so the customer can see what was new.
final class NotificationsProvider
    extends $AsyncNotifierProvider<Notifications, List<AppNotification>> {
  /// The customer's latest notifications (`GET /api/notifications`: the 20 most
  /// recent, not paginated). Empty when signed out. Rows keep their unread state
  /// from the last fetch so the customer can see what was new.
  NotificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'notificationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsHash();

  @$internal
  @override
  Notifications create() => Notifications();
}

String _$notificationsHash() => r'95c37288576979935dbea115b87f1bbcfa69fdad';

/// The customer's latest notifications (`GET /api/notifications`: the 20 most
/// recent, not paginated). Empty when signed out. Rows keep their unread state
/// from the last fetch so the customer can see what was new.

abstract class _$Notifications extends $AsyncNotifier<List<AppNotification>> {
  FutureOr<List<AppNotification>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<AppNotification>>, List<AppNotification>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<AppNotification>>,
                List<AppNotification>
              >,
              AsyncValue<List<AppNotification>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
