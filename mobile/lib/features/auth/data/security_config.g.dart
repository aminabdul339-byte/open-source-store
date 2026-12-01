// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'security_config.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loaded once and kept; a failure is kept too and retried explicitly with
/// [SecurityRetry.retrySecurityIfFailed] / `ref.invalidate`.

@ProviderFor(securityConfig)
final securityConfigProvider = SecurityConfigProvider._();

/// Loaded once and kept; a failure is kept too and retried explicitly with
/// [SecurityRetry.retrySecurityIfFailed] / `ref.invalidate`.

final class SecurityConfigProvider
    extends
        $FunctionalProvider<
          AsyncValue<SecurityConfig>,
          SecurityConfig,
          FutureOr<SecurityConfig>
        >
    with $FutureModifier<SecurityConfig>, $FutureProvider<SecurityConfig> {
  /// Loaded once and kept; a failure is kept too and retried explicitly with
  /// [SecurityRetry.retrySecurityIfFailed] / `ref.invalidate`.
  SecurityConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'securityConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$securityConfigHash();

  @$internal
  @override
  $FutureProviderElement<SecurityConfig> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SecurityConfig> create(Ref ref) {
    return securityConfig(ref);
  }
}

String _$securityConfigHash() => r'4d1e5b029f86cd5fb5ea41f1b02a6df031e8f477';
