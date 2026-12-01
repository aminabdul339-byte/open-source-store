import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_toast.dart';

part 'toaster.g.dart';

/// What screens use to show toasts. A provider (instead of calling
/// [AppToast] statically) so widget tests can record messages without the
/// overlay package being initialised.
abstract interface class Toaster {
  void success(String message);
  void error(String message);
  void info(String message);
}

class AppToastToaster implements Toaster {
  const AppToastToaster();

  @override
  void success(String message) => AppToast.success(message);

  @override
  void error(String message) => AppToast.error(message);

  @override
  void info(String message) => AppToast.info(message);
}

@Riverpod(keepAlive: true)
Toaster toaster(Ref ref) => const AppToastToaster();
