// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'locale_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Single source of truth for the app language. Widgets change it through
/// `WidgetRef.changeAppLocale` (core/l10n/locale_actions.dart), which also
/// updates easy_localization.

@ProviderFor(AppLocale)
final localeProvider = AppLocaleProvider._();

/// Single source of truth for the app language. Widgets change it through
/// `WidgetRef.changeAppLocale` (core/l10n/locale_actions.dart), which also
/// updates easy_localization.
final class AppLocaleProvider extends $NotifierProvider<AppLocale, Locale> {
  /// Single source of truth for the app language. Widgets change it through
  /// `WidgetRef.changeAppLocale` (core/l10n/locale_actions.dart), which also
  /// updates easy_localization.
  AppLocaleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLocaleHash();

  @$internal
  @override
  AppLocale create() => AppLocale();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Locale value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Locale>(value),
    );
  }
}

String _$appLocaleHash() => r'38febf71ea4b2e88fb7628534201a934629672bb';

/// Single source of truth for the app language. Widgets change it through
/// `WidgetRef.changeAppLocale` (core/l10n/locale_actions.dart), which also
/// updates easy_localization.

abstract class _$AppLocale extends $Notifier<Locale> {
  Locale build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Locale, Locale>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Locale, Locale>,
              Locale,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Locale code the API understands (`zh` -> `cn`), for the `locale` query
/// parameter of endpoints that localize their content.

@ProviderFor(apiLocaleCode)
final apiLocaleCodeProvider = ApiLocaleCodeProvider._();

/// Locale code the API understands (`zh` -> `cn`), for the `locale` query
/// parameter of endpoints that localize their content.

final class ApiLocaleCodeProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Locale code the API understands (`zh` -> `cn`), for the `locale` query
  /// parameter of endpoints that localize their content.
  ApiLocaleCodeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiLocaleCodeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiLocaleCodeHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return apiLocaleCode(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$apiLocaleCodeHash() => r'835e0eef631a33e218e1517015986130b9fb1eba';

/// Tag for the `locale` query parameter of content endpoints (see
/// [contentLocaleFor]). Depend on it so localized data refetches when the
/// language changes.

@ProviderFor(contentLocale)
final contentLocaleProvider = ContentLocaleProvider._();

/// Tag for the `locale` query parameter of content endpoints (see
/// [contentLocaleFor]). Depend on it so localized data refetches when the
/// language changes.

final class ContentLocaleProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Tag for the `locale` query parameter of content endpoints (see
  /// [contentLocaleFor]). Depend on it so localized data refetches when the
  /// language changes.
  ContentLocaleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contentLocaleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contentLocaleHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return contentLocale(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$contentLocaleHash() => r'd6d71367f75a400323bfd7ec5d847999389c2034';
