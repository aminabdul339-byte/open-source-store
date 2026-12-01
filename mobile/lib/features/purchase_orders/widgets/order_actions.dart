import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/ui/external_actions.dart';
import '../../../core/ui/toaster.dart';
import '../../search/data/search_link.dart';
import '../data/purchase_order_models.dart';

final _orderTime = DateFormat('yyyy-MM-dd HH:mm:ss', 'en');

/// `2026-11-24 18:42:10` in the device's time zone (the website's dayjs
/// `YYYY-MM-DD HH:mm:ss`).
String formatOrderTime(int epochMillis) =>
    _orderTime.format(DateTime.fromMillisecondsSinceEpoch(epochMillis));

/// Copies [text] and tells the customer, as the website's `copyToClipboard`.
Future<void> copyOrderText(WidgetRef ref, String text) async {
  final toaster = ref.read(toasterProvider);
  try {
    await Clipboard.setData(ClipboardData(text: text));
    toaster.success('Successfully copied to clipboard'.tr());
  } on Object {
    toaster.error('Failed to copy to clipboard'.tr());
  }
}

/// Opens the product of an order line: the product page for a marketplace
/// item, else the source link outside the app. The list opens by product ID
/// first ([useProductId]); the detail page only follows the source link, as
/// the website does.
void openOrderItem(
  BuildContext context,
  WidgetRef ref, {
  required String platform,
  required OrderItem item,
  required bool useProductId,
}) {
  final channel = platform.trim().toLowerCase();
  final productId = item.productId;
  if (useProductId &&
      productId != null &&
      productId.isNotEmpty &&
      const {'1688', 'taobao', 'weidian'}.contains(channel)) {
    unawaited(
      ProductRoute(channel: channel, id: productId).push<void>(context),
    );
    return;
  }
  final source = item.sourceUrl;
  if (source == null || source.isEmpty) return;
  final goods = parseGoodsExternalUrl(source);
  if (goods != null && goods.itemId.isNotEmpty) {
    unawaited(
      ProductRoute(
        channel: goods.channel,
        id: goods.itemId,
      ).push<void>(context),
    );
    return;
  }
  final url = Uri.tryParse(source);
  if (url != null && (url.scheme == 'http' || url.scheme == 'https')) {
    unawaited(ref.read(externalUrlOpenerProvider)(url));
  }
}
