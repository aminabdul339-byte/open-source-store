// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_image.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(searchImagePicker)
final searchImagePickerProvider = SearchImagePickerProvider._();

final class SearchImagePickerProvider
    extends
        $FunctionalProvider<
          SearchImagePicker,
          SearchImagePicker,
          SearchImagePicker
        >
    with $Provider<SearchImagePicker> {
  SearchImagePickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchImagePickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchImagePickerHash();

  @$internal
  @override
  $ProviderElement<SearchImagePicker> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SearchImagePicker create(Ref ref) {
    return searchImagePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchImagePicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchImagePicker>(value),
    );
  }
}

String _$searchImagePickerHash() => r'99b44366e20e1e237ea8e22b01680aa9cc562816';

@ProviderFor(searchImageCompressor)
final searchImageCompressorProvider = SearchImageCompressorProvider._();

final class SearchImageCompressorProvider
    extends
        $FunctionalProvider<
          SearchImageCompressor,
          SearchImageCompressor,
          SearchImageCompressor
        >
    with $Provider<SearchImageCompressor> {
  SearchImageCompressorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchImageCompressorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchImageCompressorHash();

  @$internal
  @override
  $ProviderElement<SearchImageCompressor> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SearchImageCompressor create(Ref ref) {
    return searchImageCompressor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchImageCompressor value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchImageCompressor>(value),
    );
  }
}

String _$searchImageCompressorHash() =>
    r'78e3b0baa8ed8dd33825d7637ffffb575e77d10f';

@ProviderFor(searchImageUploader)
final searchImageUploaderProvider = SearchImageUploaderProvider._();

final class SearchImageUploaderProvider
    extends
        $FunctionalProvider<
          SearchImageUploader,
          SearchImageUploader,
          SearchImageUploader
        >
    with $Provider<SearchImageUploader> {
  SearchImageUploaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchImageUploaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchImageUploaderHash();

  @$internal
  @override
  $ProviderElement<SearchImageUploader> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SearchImageUploader create(Ref ref) {
    return searchImageUploader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchImageUploader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchImageUploader>(value),
    );
  }
}

String _$searchImageUploaderHash() =>
    r'f27114effae06a784ec4be5d5eebc5644fb59abd';

/// The image of an image search, for the thumbnail on the results: an upload
/// id is read from the API (owner only), an https URL is shown directly (the
/// widget uses the URL, this provider returns null for it).

@ProviderFor(searchImagePreview)
final searchImagePreviewProvider = SearchImagePreviewFamily._();

/// The image of an image search, for the thumbnail on the results: an upload
/// id is read from the API (owner only), an https URL is shown directly (the
/// widget uses the URL, this provider returns null for it).

final class SearchImagePreviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  /// The image of an image search, for the thumbnail on the results: an upload
  /// id is read from the API (owner only), an https URL is shown directly (the
  /// widget uses the URL, this provider returns null for it).
  SearchImagePreviewProvider._({
    required SearchImagePreviewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'searchImagePreviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchImagePreviewHash();

  @override
  String toString() {
    return r'searchImagePreviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as String;
    return searchImagePreview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SearchImagePreviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchImagePreviewHash() =>
    r'eded09286ad13b9b40b157bfa3f0d83ddfb6e4f3';

/// The image of an image search, for the thumbnail on the results: an upload
/// id is read from the API (owner only), an https URL is shown directly (the
/// widget uses the URL, this provider returns null for it).

final class SearchImagePreviewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, String> {
  SearchImagePreviewFamily._()
    : super(
        retry: null,
        name: r'searchImagePreviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The image of an image search, for the thumbnail on the results: an upload
  /// id is read from the API (owner only), an https URL is shown directly (the
  /// widget uses the URL, this provider returns null for it).

  SearchImagePreviewProvider call(String img) =>
      SearchImagePreviewProvider._(argument: img, from: this);

  @override
  String toString() => r'searchImagePreviewProvider';
}
