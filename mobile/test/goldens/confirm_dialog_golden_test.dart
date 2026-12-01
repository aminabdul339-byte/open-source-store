import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:jiyun_app_client/shared/widgets/app_confirm_dialog.dart';

import 'golden_support.dart';

Widget _dialog() => AppConfirmDialog(
  title: 'Are you sure you want to delete this address?'.tr(),
  message: 'This action cannot be undone'.tr(),
  confirmLabel: 'Delete'.tr(),
  cancelLabel: 'Cancel'.tr(),
);

void main() {
  goldenSuite('confirm_dialog', [
    GoldenCase('dialog', _dialog),
    GoldenCase('dialog', _dialog, textScale: 1.3),
  ], scenarioHeight: 420);
}
