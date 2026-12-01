import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'toaster.dart';

/// Placeholder for screens that arrive in a later milestone: tells the
/// customer the feature is not available yet.
void showComingSoon(WidgetRef ref) =>
    ref.read(toasterProvider).info('Coming soon'.tr());
