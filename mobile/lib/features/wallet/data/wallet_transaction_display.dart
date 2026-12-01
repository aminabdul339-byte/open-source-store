import 'package:easy_localization/easy_localization.dart';

import '../../../core/currency/money.dart';

enum WalletTransactionKind {
  topUp,
  refund,
  purchase,
  shipment,
  other;

  static WalletTransactionKind fromType(String type) => switch (type) {
    'TOP_UP' => topUp,
    'REFUND' => refund,
    'PURCHASE_PAYMENT' => purchase,
    'SHIPMENT_PAYMENT' => shipment,
    _ => other,
  };

  String label(String type) => switch (this) {
    topUp => 'Recharge'.tr(),
    refund => 'Refund'.tr(),
    purchase => 'Purchase Order'.tr(),
    shipment => 'Parcel'.tr(),
    other => type,
  };
}

String formatWalletTransactionAmount(int minor, String currency) =>
    '${minor > 0 ? '+' : ''}$currency ${formatMinor(minor)}';
