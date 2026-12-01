import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/core/api/api_failure.dart';
import 'package:jiyun_app_client/features/search/data/search_image.dart';

import 'search_test_support.dart';

SearchImageUploader _uploader(
  FakeImagePicker picker,
  FakeCompressor compressor,
  FakeSearchRepository repository,
) => SearchImageUploader(
  picker: picker,
  compressor: compressor,
  repository: repository,
);

void main() {
  group('compressForSearchUpload', () {
    test('first step when it already fits', () async {
      final compressor = FakeCompressor()..sizes = [500 * 1024];
      final bytes = await compressForSearchUpload(compressor, '/a.jpg');
      expect(bytes, hasLength(500 * 1024));
      expect(compressor.calls, [(side: 1600, quality: 85)]);
    });

    test('tries smaller steps until under the 3 MB server limit', () async {
      final compressor = FakeCompressor()
        ..sizes = [4 * 1024 * 1024, 3 * 1024 * 1024 + 1, 3 * 1024 * 1024];
      final bytes = await compressForSearchUpload(compressor, '/a.jpg');
      expect(bytes, hasLength(searchImageMaxBytes));
      expect(compressor.calls.map((c) => c.side), [1600, 1280, 1024]);
      expect(compressor.calls.map((c) => c.quality), [85, 75, 65]);
    });

    test('too large after the last step', () async {
      final compressor = FakeCompressor()..sizes = [9 * 1024 * 1024];
      await expectLater(
        compressForSearchUpload(compressor, '/a.jpg'),
        throwsA(
          isA<SearchImageUnusable>().having(
            (e) => e.tooLarge,
            'tooLarge',
            true,
          ),
        ),
      );
      expect(compressor.calls, hasLength(searchImageCompressionSteps.length));
    });

    test('an unreadable image is not retried', () async {
      final compressor = FakeCompressor()..sizes = [null];
      await expectLater(
        compressForSearchUpload(compressor, '/a.jpg'),
        throwsA(
          isA<SearchImageUnusable>().having(
            (e) => e.tooLarge,
            'tooLarge',
            false,
          ),
        ),
      );
      expect(compressor.calls, hasLength(1));
    });
  });

  group('SearchImageUploader', () {
    late FakeImagePicker picker;
    late FakeCompressor compressor;
    late FakeSearchRepository repository;
    late SearchImageUploader uploader;

    setUp(() {
      picker = FakeImagePicker();
      compressor = FakeCompressor();
      repository = FakeSearchRepository();
      uploader = _uploader(picker, compressor, repository);
    });

    test('picks, compresses and uploads; the id comes back', () async {
      final outcome = await uploader.run(SearchImageSource.gallery);
      expect(outcome, isA<SearchImageUploaded>());
      expect((outcome as SearchImageUploaded).id, 'tmp_up_1');
      expect(picker.picked, [SearchImageSource.gallery]);
      expect(repository.uploads.single, hasLength(1000));
    });

    test('cancelling the picker uploads nothing', () async {
      picker.path = null;
      expect(
        await uploader.run(SearchImageSource.camera),
        isA<SearchImageCancelled>(),
      );
      expect(repository.uploads, isEmpty);
      expect(compressor.calls, isEmpty);
    });

    test('a denied camera is reported as such', () async {
      picker.error = const SearchImageCameraDenied();
      expect(
        await uploader.run(SearchImageSource.camera),
        isA<SearchImageDenied>(),
      );
    });

    test('any other picker error is a failure', () async {
      picker.error = PlatformException(code: 'no_available_camera');
      expect(
        await uploader.run(SearchImageSource.camera),
        isA<SearchImageFailed>(),
      );
    });

    test('an image that cannot fit is a failure and is not uploaded', () async {
      compressor.sizes = [8 * 1024 * 1024];
      expect(
        await uploader.run(SearchImageSource.gallery),
        isA<SearchImageFailed>(),
      );
      expect(repository.uploads, isEmpty);
    });

    test('an API failure keeps its cause (401 vs the rest)', () async {
      repository.uploadError = const UnauthorizedFailure();
      final outcome = await uploader.run(SearchImageSource.gallery);
      expect(outcome, isA<SearchImageFailed>());
      expect(
        (outcome as SearchImageFailed).failure,
        isA<UnauthorizedFailure>(),
      );

      repository.uploadError = const NetworkFailure();
      final next =
          await uploader.run(SearchImageSource.gallery) as SearchImageFailed;
      expect(next.failure, isA<NetworkFailure>());
    });
  });
}
