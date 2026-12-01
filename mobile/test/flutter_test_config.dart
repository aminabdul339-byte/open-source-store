import 'package:alchemist/alchemist.dart';

/// Goldens are CI-style only (text drawn as blocks, no shadows), so the PNGs
/// are identical on every machine. Files live next to the golden tests in
/// `test/goldens/ci/`.
Future<void> testExecutable(Future<void> Function() testMain) {
  return AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: const PlatformGoldensConfig(enabled: false),
      ciGoldensConfig: CiGoldensConfig(
        filePathResolver: (fileName, environment) => 'ci/$fileName.png',
      ),
    ),
    run: testMain,
  );
}
