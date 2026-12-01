// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(Session)
final sessionProvider = SessionProvider._();

final class SessionProvider extends $NotifierProvider<Session, SessionState> {
  SessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionHash();

  @$internal
  @override
  Session create() => Session();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionState>(value),
    );
  }
}

String _$sessionHash() => r'8e418e18e6382b11a7d7a74f1e22cd1084d9de2c';

abstract class _$Session extends $Notifier<SessionState> {
  SessionState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SessionState, SessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SessionState, SessionState>,
              SessionState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(sessionListenable)
final sessionListenableProvider = SessionListenableProvider._();

final class SessionListenableProvider
    extends
        $FunctionalProvider<
          SessionListenable,
          SessionListenable,
          SessionListenable
        >
    with $Provider<SessionListenable> {
  SessionListenableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionListenableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionListenableHash();

  @$internal
  @override
  $ProviderElement<SessionListenable> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionListenable create(Ref ref) {
    return sessionListenable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionListenable value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionListenable>(value),
    );
  }
}

String _$sessionListenableHash() => r'714653c59bf9fa30ed0242dfeb6fe3225af0b77d';
