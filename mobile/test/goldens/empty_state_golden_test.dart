import 'package:easy_localization/easy_localization.dart';
import 'package:jiyun_app_client/shared/widgets/empty_state.dart';

import 'golden_support.dart';

void main() {
  goldenSuite('empty_state', [
    GoldenCase(
      'standard',
      () => EmptyState(
        illustration: EmptyIllustration.addresses,
        caption: 'No saved addresses'.tr(),
      ),
    ),
    GoldenCase(
      'cart',
      () => EmptyState(
        illustration: EmptyIllustration.cart,
        caption: 'Your cart is empty!'.tr(),
        actionLabel: 'START SHOPPING'.tr(),
        onAction: () {},
        style: EmptyStateStyle.cart,
      ),
    ),
  ]);
}
