// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The network result for `GET /api/me`. Invalidate this provider to refresh;
/// its future waits for the request even when [meProfileProvider] has a value.

@ProviderFor(me)
final meProvider = MeProvider._();

/// The network result for `GET /api/me`. Invalidate this provider to refresh;
/// its future waits for the request even when [meProfileProvider] has a value.

final class MeProvider
    extends $FunctionalProvider<AsyncValue<Me?>, Me?, FutureOr<Me?>>
    with $FutureModifier<Me?>, $FutureProvider<Me?> {
  /// The network result for `GET /api/me`. Invalidate this provider to refresh;
  /// its future waits for the request even when [meProfileProvider] has a value.
  MeProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'meProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meHash();

  @$internal
  @override
  $FutureProviderElement<Me?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Me?> create(Ref ref) {
    return me(ref);
  }
}

String _$meHash() => r'5605e8d22cd9bd7d14a9467704e1559b13b729d3';

/// Profile for display. Only the active session's cache may fill a pending
/// request or a failed refresh.

@ProviderFor(meProfile)
final meProfileProvider = MeProfileProvider._();

/// Profile for display. Only the active session's cache may fill a pending
/// request or a failed refresh.

final class MeProfileProvider
    extends
        $FunctionalProvider<AsyncValue<Me?>, AsyncValue<Me?>, AsyncValue<Me?>>
    with $Provider<AsyncValue<Me?>> {
  /// Profile for display. Only the active session's cache may fill a pending
  /// request or a failed refresh.
  MeProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meProfileProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meProfileHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<Me?>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AsyncValue<Me?> create(Ref ref) {
    return meProfile(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<Me?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<Me?>>(value),
    );
  }
}

String _$meProfileHash() => r'97a65a3d5608a15c82810412984c791fd736dfd2';

@ProviderFor(_CachedMe)
final _cachedMeProvider = _CachedMeFamily._();

final class _CachedMeProvider extends $AsyncNotifierProvider<_CachedMe, Me?> {
  _CachedMeProvider._({
    required _CachedMeFamily super.from,
    required SignedIn super.argument,
  }) : super(
         retry: null,
         name: r'_cachedMeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$_cachedMeHash();

  @override
  String toString() {
    return r'_cachedMeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  _CachedMe create() => _CachedMe();

  @override
  bool operator ==(Object other) {
    return other is _CachedMeProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$_cachedMeHash() => r'a2b2b0cd298cce812c1a1e5cadaf9ca46eba092d';

final class _CachedMeFamily extends $Family
    with
        $ClassFamilyOverride<
          _CachedMe,
          AsyncValue<Me?>,
          Me?,
          FutureOr<Me?>,
          SignedIn
        > {
  _CachedMeFamily._()
    : super(
        retry: null,
        name: r'_cachedMeProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  _CachedMeProvider call(SignedIn session) =>
      _CachedMeProvider._(argument: session, from: this);

  @override
  String toString() => r'_cachedMeProvider';
}

abstract class _$CachedMe extends $AsyncNotifier<Me?> {
  late final _$args = ref.$arg as SignedIn;
  SignedIn get session => _$args;

  FutureOr<Me?> build(SignedIn session);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Me?>, Me?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Me?>, Me?>,
              AsyncValue<Me?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
