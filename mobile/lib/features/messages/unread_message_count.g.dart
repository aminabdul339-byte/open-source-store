// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'unread_message_count.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Unread notifications among the latest ones (`GET /api/notifications`,
/// which returns the 20 most recent), for the Home bell badge. 0 when signed
/// out. Not kept alive: Home refetches it when it is shown again.
/// Messages invalidates it after marking notifications read on the server
/// and on pull to refresh. The bell also refetches after the page closes.

@ProviderFor(unreadMessageCount)
final unreadMessageCountProvider = UnreadMessageCountProvider._();

/// Unread notifications among the latest ones (`GET /api/notifications`,
/// which returns the 20 most recent), for the Home bell badge. 0 when signed
/// out. Not kept alive: Home refetches it when it is shown again.
/// Messages invalidates it after marking notifications read on the server
/// and on pull to refresh. The bell also refetches after the page closes.

final class UnreadMessageCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// Unread notifications among the latest ones (`GET /api/notifications`,
  /// which returns the 20 most recent), for the Home bell badge. 0 when signed
  /// out. Not kept alive: Home refetches it when it is shown again.
  /// Messages invalidates it after marking notifications read on the server
  /// and on pull to refresh. The bell also refetches after the page closes.
  UnreadMessageCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'unreadMessageCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unreadMessageCountHash();

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    return unreadMessageCount(ref);
  }
}

String _$unreadMessageCountHash() =>
    r'b6d09fa8363b1f329997c45dd7cd74721d8d59b3';
