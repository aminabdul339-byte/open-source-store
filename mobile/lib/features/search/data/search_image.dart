import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_failure.dart';
import 'search_repository.dart';

part 'search_image.g.dart';

/// The server accepts PNG / JPEG up to 3 MB (`IMAGE_MAX_BYTES`,
/// `server/client-images.ts`) and 20 megapixels.
const searchImageMaxBytes = 3 * 1024 * 1024;

enum SearchImageSource { camera, gallery }

/// Longest-side target and JPEG quality tried in turn until the file fits.
const searchImageCompressionSteps = <({int side, int quality})>[
  (side: 1600, quality: 85),
  (side: 1280, quality: 75),
  (side: 1024, quality: 65),
  (side: 800, quality: 55),
];

/// Picks a photo; returns its file path, or null when the customer cancels.
/// Throws [SearchImageCameraDenied] when camera access is refused.
abstract interface class SearchImagePicker {
  Future<String?> pick(SearchImageSource source);
}

/// Re-encodes the image at [path] as a JPEG whose sides are scaled towards
/// [side] px; null when it cannot be read.
abstract interface class SearchImageCompressor {
  Future<Uint8List?> toJpeg(
    String path, {
    required int side,
    required int quality,
  });
}

class SearchImageCameraDenied implements Exception {
  const SearchImageCameraDenied();
}

/// The picked image could not be read, or no compression step made it small
/// enough for the server.
class SearchImageUnusable implements Exception {
  const SearchImageUnusable(this.tooLarge);
  final bool tooLarge;
}

/// JPEG bytes of the image at [path] that fit the server limit.
Future<Uint8List> compressForSearchUpload(
  SearchImageCompressor compressor,
  String path, {
  int maxBytes = searchImageMaxBytes,
}) async {
  for (final step in searchImageCompressionSteps) {
    final bytes = await compressor.toJpeg(
      path,
      side: step.side,
      quality: step.quality,
    );
    if (bytes == null || bytes.isEmpty) throw const SearchImageUnusable(false);
    if (bytes.length <= maxBytes) return bytes;
  }
  throw const SearchImageUnusable(true);
}

sealed class SearchImageOutcome {
  const SearchImageOutcome();
}

/// Uploaded; search with [id].
final class SearchImageUploaded extends SearchImageOutcome {
  const SearchImageUploaded(this.id);
  final String id;
}

final class SearchImageCancelled extends SearchImageOutcome {
  const SearchImageCancelled();
}

final class SearchImageDenied extends SearchImageOutcome {
  const SearchImageDenied();
}

/// Reading, compressing or uploading failed. [failure] is set for an API
/// error (a 401 sends the customer to sign in).
final class SearchImageFailed extends SearchImageOutcome {
  const SearchImageFailed([this.failure]);
  final ApiFailure? failure;
}

/// Pick, compress and upload one search image.
class SearchImageUploader {
  const SearchImageUploader({
    required this.picker,
    required this.compressor,
    required this.repository,
  });

  final SearchImagePicker picker;
  final SearchImageCompressor compressor;
  final SearchRepository repository;

  Future<SearchImageOutcome> run(SearchImageSource source) async {
    final String? path;
    try {
      path = await picker.pick(source);
    } on SearchImageCameraDenied {
      return const SearchImageDenied();
    } on Object {
      return const SearchImageFailed();
    }
    if (path == null) return const SearchImageCancelled();
    try {
      final bytes = await compressForSearchUpload(compressor, path);
      return SearchImageUploaded(await repository.uploadSearchImage(bytes));
    } on ApiFailure catch (failure) {
      return SearchImageFailed(failure);
    } on Object {
      return const SearchImageFailed();
    }
  }
}

class _PluginPicker implements SearchImagePicker {
  const _PluginPicker();

  @override
  Future<String?> pick(SearchImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: switch (source) {
          SearchImageSource.camera => ImageSource.camera,
          SearchImageSource.gallery => ImageSource.gallery,
        },
        requestFullMetadata: false,
      );
      return file?.path;
    } on PlatformException catch (error) {
      if (error.code == 'camera_access_denied') {
        throw const SearchImageCameraDenied();
      }
      rethrow;
    }
  }
}

class _PluginCompressor implements SearchImageCompressor {
  const _PluginCompressor();

  @override
  Future<Uint8List?> toJpeg(
    String path, {
    required int side,
    required int quality,
  }) => FlutterImageCompress.compressWithFile(
    path,
    minWidth: side,
    minHeight: side,
    quality: quality,
    format: CompressFormat.jpeg,
  );
}

@Riverpod(keepAlive: true)
SearchImagePicker searchImagePicker(Ref ref) => const _PluginPicker();

@Riverpod(keepAlive: true)
SearchImageCompressor searchImageCompressor(Ref ref) =>
    const _PluginCompressor();

@Riverpod(keepAlive: true)
SearchImageUploader searchImageUploader(Ref ref) => SearchImageUploader(
  picker: ref.watch(searchImagePickerProvider),
  compressor: ref.watch(searchImageCompressorProvider),
  repository: ref.watch(searchRepositoryProvider),
);

/// The image of an image search, for the thumbnail on the results: an upload
/// id is read from the API (owner only), an https URL is shown directly (the
/// widget uses the URL, this provider returns null for it).
@riverpod
Future<Uint8List?> searchImagePreview(Ref ref, String img) async {
  if (RegExp('^https?://', caseSensitive: false).hasMatch(img)) return null;
  return Uint8List.fromList(
    await ref.read(searchRepositoryProvider).readUploadedImage(img),
  );
}
